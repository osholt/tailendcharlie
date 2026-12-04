#!/usr/bin/env bash
# Fail closed when staging and production share a resolved address.
set -euo pipefail

production=${1:-}
staging=${2:-}
if ! [[ "$production" =~ ^[a-zA-Z0-9:.][-a-zA-Z0-9:.]*$ && "$staging" =~ ^[a-zA-Z0-9:.][-a-zA-Z0-9:.]*$ ]]; then
    echo '::error::configure a separate staging relay' >&2
    exit 1
fi
if ! production_ips=$(getent ahosts "$production" | awk '{print $1}' | sort -u) \
    || ! staging_ips=$(getent ahosts "$staging" | awk '{print $1}' | sort -u) \
    || test -z "$production_ips" || test -z "$staging_ips"; then
    echo '::error::could not resolve both relay endpoints' >&2
    exit 1
fi
shared_ips=$(comm -12 <(printf '%s\n' "$production_ips") <(printf '%s\n' "$staging_ips"))
if test -n "$shared_ips"; then
    echo '::error::the staging and production relays resolve to a shared address' >&2
    exit 1
fi
