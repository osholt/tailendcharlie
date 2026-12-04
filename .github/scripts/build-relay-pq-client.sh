#!/usr/bin/env bash
# Build a client for the relay canary without changing the runner's system SSH.
set -euo pipefail
destination=${1:?provide the client directory}
mode=${2:-client}
case "$mode" in client|rehearsal) ;; *) exit 2 ;; esac
work=$(mktemp -d "${RUNNER_TEMP:?}/relay-ssh-build.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
cd "$work"

ssh_archive=openssh-10.6p2.tar.gz
ssl_archive=openssl-3.5.10.tar.gz
for mirror in cdn.openbsd.org cloudflare.cdn.openbsd.org mirror.leaseweb.com; do
    if curl -fsSL --connect-timeout 8 --max-time 60 -o "$ssh_archive" \
        "https://$mirror/pub/OpenBSD/OpenSSH/portable/$ssh_archive"; then
        break
    fi
done
curl -fsSL --retry 3 --max-time 300 -o "$ssl_archive" \
    "https://github.com/openssl/openssl/releases/download/openssl-3.5.10/$ssl_archive"
printf '%s\n' \
    "9ae44872090cf2f06b3cf9ff147e7f16f309671340763ed2f99248398ae29d5b  $ssh_archive" \
    "809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03  $ssl_archive" \
    | sha256sum -c -
tar -xzf "$ssh_archive"
tar -xzf "$ssl_archive"

jobs=$(getconf _NPROCESSORS_ONLN)
if [ "$jobs" -gt 4 ]; then
    jobs=4
fi
exec 3>&2
show_build_failure() {
    local status=$?
    tail -80 "$RUNNER_TEMP/relay-pq-build.log" >&3 || true
    exit "$status"
}
trap show_build_failure ERR
{
    cd "$work/openssl-3.5.10"
    ./Configure linux-x86_64 --prefix="$work/crypto" --libdir=lib no-shared no-tests no-docs
    make -j"$jobs" build_sw
    make install_sw

    cd "$work/openssh-10.6p2"
    options=(--with-ssl-dir="$work/crypto")
    targets=(ssh)
    if [ "$mode" = rehearsal ]; then
        options+=(--libexecdir="$destination/libexec" --with-pam
            --with-privsep-path="$destination/empty")
        targets+=(sshd sshd-session sshd-auth ssh-keygen)
    fi
    CFLAGS='-O2 -D_FORTIFY_SOURCE=3 -fstack-protector-strong' LDFLAGS='-Wl,-z,relro,-z,now' \
        ./configure "${options[@]}"
    make -j"$jobs" "${targets[@]}"
    install -D -m 0755 ssh "$destination/ssh"
    if [ "$mode" = rehearsal ]; then
        install -D -m 0755 ssh-keygen "$destination/ssh-keygen"
        install -D -m 0755 sshd "$destination/sshd"
        install -D -m 0755 sshd-session "$destination/libexec/sshd-session"
        install -D -m 0755 sshd-auth "$destination/libexec/sshd-auth"
    fi
} > "$RUNNER_TEMP/relay-pq-build.log" 2>&1
trap - ERR
linkage=$(ldd "$destination/ssh")
if grep -E 'lib(ssl|crypto)\.so|not found' <<<"$linkage"; then
    echo "Unexpected dynamic crypto dependency in relay SSH client" >&2
    exit 1
fi
"$destination/ssh" -V
"$destination/ssh" -Q key | grep -Fx ssh-mldsa44-ed25519
"$destination/ssh" -Q kex | grep -Fx mlkem768x25519-sha256
