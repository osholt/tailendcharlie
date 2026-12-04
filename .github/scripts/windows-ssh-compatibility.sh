#!/usr/bin/env bash
set -euo pipefail
export PATH=/usr/bin:/usr/sbin
test "${RUNNER_ENVIRONMENT:-}" = github-hosted
umask 077

cygcheck -c openssh libssl3
ssh -V
ssh -Q key | grep -Fx ssh-mldsa44-ed25519
ssh -Q kex | grep -Fx mlkem768x25519-sha256
test -d /var/empty || install -d -m 0755 /var/empty

user=$(id -un)
login_home=$(getent passwd "$user" | cut -d: -f6)
[[ "$login_home" == /home/* && -d "$login_home" ]]
chmod go-w "$login_home"
work=$(mktemp -d "$login_home/windows-pq-ssh.XXXXXX")
listener=
cleanup() {
    local result=$?
    if test -n "$listener"; then kill "$listener" 2>/dev/null || true; fi
    if test "$result" -ne 0; then
        for log in "$work"/*.log; do
            if test -f "$log"; then tail -50 "$log" >&2 || true; fi
        done
    fi
    rm -rf -- "$work"
}
trap cleanup EXIT
for identity in host client; do
    ssh-keygen -q -t mldsa44-ed25519 -N '' -f "$work/$identity"
done
cat > "$work/sshd_config" <<CONF
ListenAddress 127.0.0.1:22222
AddressFamily inet
PidFile $work/sshd.pid
HostKey $work/host
AuthorizedKeysFile $work/authorized_keys
HostKeyAlgorithms ssh-mldsa44-ed25519
PubkeyAcceptedAlgorithms ssh-mldsa44-ed25519
KexAlgorithms mlkem768x25519-sha256
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
DisableForwarding yes
PermitUserEnvironment no
CONF
printf 'restrict %s\n' "$(cat "$work/client.pub")" > "$work/authorized_keys"
printf '[127.0.0.1]:22222 %s\n' "$(cat "$work/host.pub")" > "$work/known_hosts"
/usr/sbin/sshd -t -f "$work/sshd_config"
/usr/sbin/sshd -D -E "$work/server.log" -f "$work/sshd_config" &
listener=$!
for attempt in {1..10}; do
    test "$attempt" -lt 10
    kill -0 "$listener"
    if grep -Fq 'Server listening on 127.0.0.1 port 22222' "$work/server.log"; then break; fi
    sleep 1
done
client=(ssh -F /dev/null -l "$user" -p 22222 -i "$work/client"
    -o "UserKnownHostsFile=$work/known_hosts" -o GlobalKnownHostsFile=/dev/null
    -o StrictHostKeyChecking=yes -o BatchMode=yes -o IdentitiesOnly=yes -o IdentityAgent=none
    -o HostKeyAlgorithms=ssh-mldsa44-ed25519 -o PubkeyAcceptedAlgorithms=ssh-mldsa44-ed25519
    -o ConnectTimeout=5)
result=$("${client[@]}" -vvv -E "$work/client.log" -o KexAlgorithms=mlkem768x25519-sha256 127.0.0.1 'printf windows-pq-verified')
test "$result" = windows-pq-verified
grep -Fq 'kex: algorithm: mlkem768x25519-sha256' "$work/client.log"
grep -Fq 'kex: host key algorithm: ssh-mldsa44-ed25519' "$work/client.log"
grep -Fq 'signing using ssh-mldsa44-ed25519' "$work/client.log"
if "${client[@]}" -o KexAlgorithms=curve25519-sha256 127.0.0.1 'exit 0' 2> "$work/classical.log"; then
    echo 'A classical-only session was unexpectedly accepted.' >&2
    exit 1
fi
grep -Fq 'no matching key exchange method found' "$work/classical.log"
printf '%s\n' 'Verified pinned composite host and user signatures, ML-KEM-768/X25519, and rejection of a classical-only offer.'
