#!/usr/bin/env bash
# Part of the APK.audio project — http://APK.audio — made by Anthony Kuzub
# MIT Licence. Full text in LICENSE at the root.
# ✅ This repo's checks, as one command (2026-10-30 audit, Broker #3).
#     SRC/check.sh          static checks + the ACL test on a throwaway broker
#     SRC/check.sh --static   static checks only (no docker run)
# Run by hand before a push — the root CI deliberately verifies nothing.
# NEVER TOUCHES Broker-Mosquitto: the ACL test starts its own broker on :18830
# and removes it on exit; everything else reads files.
#   1  every compose file in Docker/ parses (`docker compose config -q`), each
#      overlay layered over docker-compose.yml the way it is used
#   2  every script here is valid bash
#   3  the variants do not drift: mosquitto_local_operator.conf is
#      mosquitto_local.conf plus exactly its two security lines, and every
#      variant persists to /mosquitto/data/ with unbounded queues
#   4  the broker base image is pinned to a patch release, and the scripts that
#      run mosquitto tools use the same tag
#   5  SRC/test_operator_acl.sh (unless --static)
set -uo pipefail
# The stack root: this file lives in SRC/ (naming.sh: no loose files at a stack root).
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$HERE" || exit 2
fail=0
ok()  { echo "✅ $*"; }
bad() { echo "❌ $*"; fail=$((fail + 1)); }

# 1 compose
for f in Docker/*.yml; do
    if [ "$f" = Docker/docker-compose.yml ]; then args=(-f "$f"); else args=(-f Docker/docker-compose.yml -f "$f"); fi
    out="$(docker compose "${args[@]}" config -q 2>&1)" && ok "compose $f" || bad "compose $f: $out"
done

# 2 bash
for f in SRC/*.sh; do
    bash -n "$f" && ok "bash -n $f" || bad "bash -n $f"
done

# 3 drift between variants (comments and blank lines are not config)
lines() { grep -v '^[[:space:]]*#' "$1" | grep -v '^[[:space:]]*$'; }
delta="$(diff <(lines SRC/mosquitto_local.conf) <(lines SRC/mosquitto_local_operator.conf) | grep '^[<>]')"
want=$'> password_file /mosquitto/operator/passwd\n> acl_file      /mosquitto/operator/acl'
[ "$delta" = "$want" ] && ok "operator variant = local + password_file + acl_file" \
    || bad "mosquitto_local_operator.conf drifted from mosquitto_local.conf:"$'\n'"$delta"
for f in SRC/mosquitto*.conf; do
    case "$f" in *bridge*) continue ;; esac
    lines "$f" | grep -qx 'persistence_location /mosquitto/data/' \
        && lines "$f" | grep -qx 'max_queued_messages 0' \
        && ok "$f persists and queues like the rest" || bad "$f: persistence/queue block differs"
done

# 4 pinned base image
pin="$(sed -n 's/^FROM eclipse-mosquitto:\([^ ]*\).*/\1/p' Docker/Dockerfile.broker)"
[[ "$pin" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && ok "Dockerfile.broker pins eclipse-mosquitto:$pin" \
    || bad "Dockerfile.broker base is '$pin', not a patch release"
for f in SRC/mint_operator_credentials.sh SRC/mint_broker_credentials.sh SRC/test_operator_acl.sh SRC/own_by_broker.sh; do
    grep -q "eclipse-mosquitto:$pin" "$f" && ok "$f uses eclipse-mosquitto:$pin" || bad "$f does not use eclipse-mosquitto:$pin"
done

# 5 behaviour
if [ "${1:-}" != --static ]; then
    "$HERE/SRC/test_operator_acl.sh" && ok "test_operator_acl.sh" || bad "test_operator_acl.sh"
fi

echo "— $fail failed"
[ "$fail" -eq 0 ]
