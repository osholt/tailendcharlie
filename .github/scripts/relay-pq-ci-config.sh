#!/usr/bin/env bash
# Construct a private, job-local two-hop SSH configuration for relay CI.
set -euo pipefail
umask 077

client=${1:?provide the verified OpenSSH client path}
[ "$#" -eq 1 ]
[ -x "$client" ]
[[ "$client" =~ ^/[a-zA-Z0-9_./-]+$ ]] || { echo "Unexpected client path" >&2; exit 1; }
[[ "${RELAY_DEPLOY_HOST:-}" =~ ^[a-zA-Z0-9:.][-a-zA-Z0-9:.]*$ ]] \
    || { echo "Invalid relay host" >&2; exit 1; }
[[ "${RELAY_DEPLOY_USER:-}" =~ ^[a-z_][a-zA-Z0-9_-]*$ ]] \
    || { echo "Invalid relay user" >&2; exit 1; }
[[ "${RUNNER_TEMP:-}" =~ ^/[a-zA-Z0-9_./-]+$ ]] \
    || { echo "Unexpected runner temporary directory" >&2; exit 1; }

: "${RELAY_DEPLOY_KNOWN_HOSTS:?missing outer host pin}"
: "${RELAY_PQ_HOST_PIN:?missing composite host pin}"
: "${RELAY_PQ_TRANSPORT_KEY:?missing restricted transport key}"
: "${RELAY_PQ_DEPLOY_KEY:?missing composite deploy key}"
dir=$(mktemp -d "$RUNNER_TEMP/relay-pq.XXXXXX")
trap 'rm -rf -- "$dir"' EXIT
printf '%s\n' "$RELAY_DEPLOY_KNOWN_HOSTS" > "$dir/transport-hosts"
printf '%s\n' "$RELAY_PQ_HOST_PIN" > "$dir/composite-hosts"
printf '%s\n' "$RELAY_PQ_TRANSPORT_KEY" > "$dir/transport-key"
printf '%s\n' "$RELAY_PQ_DEPLOY_KEY" > "$dir/deploy-key"
config="$dir/config"
cat > "$config" <<CFG
Host relay-pq-transport
  HostName $RELAY_DEPLOY_HOST
  User $RELAY_DEPLOY_USER
  IdentityFile $dir/transport-key
  UserKnownHostsFile $dir/transport-hosts
  PubkeyAcceptedAlgorithms ecdsa-sha2-nistp384
  KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com

Host oracle-relay
  HostName 127.0.0.1
  Port 22222
  User $RELAY_DEPLOY_USER
  IdentityFile $dir/deploy-key
  HostKeyAlias oracle-relay-pq
  UserKnownHostsFile $dir/composite-hosts
  KexAlgorithms mlkem768x25519-sha256
  HostKeyAlgorithms ssh-mldsa44-ed25519
  PubkeyAcceptedAlgorithms ssh-mldsa44-ed25519
  ProxyCommand $client -F $config -T relay-pq-transport

Host *
  GlobalKnownHostsFile /dev/null
  IdentitiesOnly yes
  IdentityAgent none
  StrictHostKeyChecking yes
  BatchMode yes
  RequestTTY no
  ConnectTimeout 20
  ServerAliveInterval 30
CFG
"$client" -F "$config" -G relay-pq-transport >/dev/null
"$client" -F "$config" -G oracle-relay >/dev/null
printf '#!/usr/bin/env bash\nexec %q -F %q "$@"\n' "$client" "$config" > "$dir/ssh"
chmod 700 "$dir/ssh"
trap - EXIT
printf '%s\n' "$dir/ssh"
