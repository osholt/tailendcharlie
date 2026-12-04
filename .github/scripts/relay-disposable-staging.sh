#!/usr/bin/env bash
# Run the relay staging gate with synthetic data on a fresh GitHub-hosted VM.
set -euo pipefail
umask 077
test "${RUNNER_ENVIRONMENT:-}" = github-hosted
test ! -e /etc/relay-deploy.conf
revision=${REHEARSAL_REVISION:?a full main commit is required}
[[ "$revision" =~ ^[0-9a-f]{40}$ ]]
bundle="$RUNNER_TEMP/relay-pq-client"
for executable in ssh ssh-keygen sshd libexec/sshd-session libexec/sshd-auth; do
    test -x "$bundle/$executable" || { echo "Missing rehearsal SSH tool: $executable" >&2; exit 1; }
done
root=$(mktemp -d "$RUNNER_TEMP/relay-rehearsal.XXXXXX")
workspace=$PWD
repo="$root/checkout"
guard=/usr/local/bin/relay-disposable-deploy
test ! -e "$guard"

staging_compose=(docker compose --env-file deploy/.env.preproduction -f deploy/compose.preproduction.yaml)
cleanup() {
    local status=$? listener
    for listener in outer inner; do
        if test -s "$root/$listener.pid"; then
            sudo kill "$(cat "$root/$listener.pid")" || true
        fi
    done
    if test -r "$repo/deploy/.env.preproduction"; then
        (
            cd "$repo" || exit
            if test "$status" -ne 0; then
                "${staging_compose[@]}" ps --all || true
                "${staging_compose[@]}" logs --tail 60 || true
            fi
            "${staging_compose[@]}" down --volumes || true
        )
        docker network rm ride-relay_default >/dev/null || true
    fi
    if test "$status" -ne 0; then
        for log in "$root"/*.log; do
            if test -f "$log"; then sudo tail -35 "$log" >&2 || true; fi
        done
    fi
    if test -n "${wrapper:-}"; then rm -rf -- "$(dirname "$wrapper")"; fi
    sudo rm -f -- "$guard"
    rm -rf -- "$root"
}
trap cleanup EXIT

# Docker preserves COPY modes. Source files must be readable by the image's
# unprivileged user. The parent directory and generated credentials stay private.
(
    umask 022
    git clone --quiet --no-tags --single-branch --branch main "https://github.com/${GITHUB_REPOSITORY}.git" "$repo"
    git -C "$repo" merge-base --is-ancestor "$revision" origin/main
    git -C "$repo" checkout --quiet --detach "$revision"
)
test "$(stat -c %a "$repo/apps/server/pyproject.toml")" = 644
sudo install -m 0755 "$repo/deploy/relay-deploy-command" "$guard"
mkdir "$root/state"

python3 - "$repo/deploy" <<'PY'
import pathlib
import secrets
import sys

env_file = pathlib.Path(sys.argv[1]) / '.env.preproduction'
values = {
    'RIDE_RELAY_PREPRODUCTION_DOMAIN': 'relay-pq.invalid',
    'PREPRODUCTION_POSTGRES_PASSWORD': secrets.token_hex(24),
    'PREPRODUCTION_RIDE_RELAY_DATA_ENCRYPTION_KEY': secrets.token_urlsafe(32),
    'PREPRODUCTION_RIDE_RELAY_CURSOR_SIGNING_KEY': secrets.token_urlsafe(32),
}
env_file.write_text(''.join(f'{name}={value}\n' for name, value in values.items()))
for name, value in values.items():
    if name.startswith('PREPRODUCTION_'):
        print(f'::add-mask::{value}')
PY
docker network create ride-relay_default >/dev/null

for spec in 'outer-host ed25519' 'outer-user ecdsa -b 384' 'inner-host mldsa44-ed25519' 'inner-user mldsa44-ed25519'; do
    read -r -a key <<< "$spec"
    "$bundle/ssh-keygen" -q -N '' -f "$root/${key[0]}" -t "${key[@]:1}"
done
printf 'restrict,command="/usr/bin/nc 127.0.0.1 22222" %s\n' "$(cat "$root/outer-user.pub")" > "$root/outer.keys"
printf 'restrict,command="%s" %s\n' "$guard" "$(cat "$root/inner-user.pub")" > "$root/inner.keys"

user=$(id -un)
for listener in outer inner; do
    cat > "$root/$listener.conf" <<CFG
HostKey $root/$listener-host
PidFile $root/$listener.pid
AuthorizedKeysFile $root/$listener.keys
AllowUsers $user
AuthenticationMethods publickey
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
UsePAM yes
DisableForwarding yes
PermitUserEnvironment no
CFG
done
cat >> "$root/outer.conf" <<'CFG'
ListenAddress 127.0.0.1:22
HostKeyAlgorithms ssh-ed25519
PubkeyAcceptedAlgorithms ecdsa-sha2-nistp384
KexAlgorithms sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com
CFG
cat >> "$root/inner.conf" <<CFG
ListenAddress 127.0.0.1:22222
HostKeyAlgorithms ssh-mldsa44-ed25519
PubkeyAcceptedAlgorithms ssh-mldsa44-ed25519
KexAlgorithms mlkem768x25519-sha256
SetEnv RELAY_DEPLOY_REPO=$repo RELAY_DEPLOY_STATE_DIR=$root/state
CFG
sudo install -d -m 0755 -o root -g root "$bundle/empty" /run/sshd
if test -n "$(ss -Hln 'sport = :22')"; then
    sudo systemctl stop ssh.socket ssh.service
fi
for listener in inner outer; do
    sudo "$bundle/sshd" -t -f "$root/$listener.conf"
    sudo "$bundle/sshd" -E "$root/$listener.log" -f "$root/$listener.conf"
done

export RELAY_DEPLOY_HOST=127.0.0.1 RELAY_DEPLOY_USER="$user"
RELAY_DEPLOY_KNOWN_HOSTS="127.0.0.1 $(cat "$root/outer-host.pub")"
RELAY_PQ_HOST_PIN="oracle-relay-pq $(cat "$root/inner-host.pub")"
RELAY_PQ_TRANSPORT_KEY=$(cat "$root/outer-user")
RELAY_PQ_DEPLOY_KEY=$(cat "$root/inner-user")
export RELAY_DEPLOY_KNOWN_HOSTS RELAY_PQ_HOST_PIN RELAY_PQ_TRANSPORT_KEY RELAY_PQ_DEPLOY_KEY
wrapper=$(bash "$workspace/.github/scripts/relay-pq-ci-config.sh" "$bundle/ssh")
unset RELAY_PQ_TRANSPORT_KEY RELAY_PQ_DEPLOY_KEY
if "$wrapper" oracle-relay probe-disallowed 2> "$root/refusal.log"; then
    echo 'The restricted deployment key accepted an invalid command.' >&2
    exit 1
fi
grep -Fq 'relay-deploy: refused.' "$root/refusal.log"

proof="$root/staging-ssh.log"
"$wrapper" -vvv -E "$proof" oracle-relay "staging $revision"
grep -Fq 'kex: algorithm: mlkem768x25519-sha256' "$proof"
grep -Fq 'kex: host key algorithm: ssh-mldsa44-ed25519' "$proof"
grep -Fq 'signing using ssh-mldsa44-ed25519' "$proof"
test "$(cat "$root/state/staging.commit")" = "$revision"
test -z "$(docker ps --quiet --filter label=com.docker.compose.project=ride-relay-preproduction)"
test -z "$(docker ps --quiet --filter label=com.docker.compose.project=ride-relay)"
test ! -e "$root/state/production.commit"
printf 'Composite SSH staging and cleanup passed for %s.\n' "$revision"
