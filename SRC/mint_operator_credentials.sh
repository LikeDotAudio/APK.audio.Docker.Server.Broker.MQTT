#!/usr/bin/env bash
# Part of the APK.audio project — http://APK.audio — made by Anthony Kuzub
# MIT Licence. Full text in LICENSE at the root.
# Mint the live broker's operator files: SRC/operator/passwd and SRC/operator/acl
# (a copy of acl.local), both the broker's own — owner 1883, mode 0600 (PLAN-3394.01).
#     APK_MQTT_OPERATOR_PASSWORD=… APK_MQTT_MACHINE_PASSWORD=… ./SRC/mint_operator_credentials.sh
#     ./SRC/mint_operator_credentials.sh            # unset ones are generated and printed ONCE
#     ./SRC/mint_operator_credentials.sh <dir>      # anywhere else (the ACL test uses a temp dir)
# Two identities, the two acl.local names:
#   apkaudio-operator  the shell (Portal-OsApi) — the only writer of machine commands
#   apkaudio-machine   a machine agent's ear — may hear a command, nothing else
# Give the same values to the processes that use them, from the environment
# and never from a config.ini (those are published to the bus retained):
#   Portal-OsApi        APK_MQTT_OPERATOR_USERNAME=apkaudio-operator APK_MQTT_OPERATOR_PASSWORD=…
#   PLUGIN.MACHINE APK_MACHINE_MQTT_USERNAME=apkaudio-machine  APK_MACHINE_MQTT_PASSWORD=…
# NOTHING HERE GOES IN GIT: SRC/operator/ is gitignored. An existing passwd is
# never overwritten — delete it to re-mint; run again with it in place and only
# the acl is refreshed from acl.local (the broker reads it at start or SIGHUP).
# mosquitto_passwd runs from the broker image, so the host needs only docker.
# THE ACL IS A COPY, NOT A MOUNT OF acl.local: mosquitto wants its acl owned by
# its own uid and not world readable (LOOSE-mosquitto21-perms), and a file in
# git cannot be that and stay editable. own_by_broker.sh says how, and what it
# prints when it cannot (no root and no docker): two sudo lines, exit 3.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR="${1:-$HERE/operator}"
IMAGE="${APK_BROKER_IMAGE:-eclipse-mosquitto:2.0}"

# shellcheck source=own_by_broker.sh
. "$HERE/own_by_broker.sh"

mkdir -p "$DIR"
DIR="$(cd "$DIR" && pwd)"

mint() {   # mint <user> <password-or-empty>
    local user="$1" pass="$2" said=""
    if [ -z "$pass" ]; then
        pass="$(head -c 18 /dev/urandom | base64 | tr -d '/+=')"
        said="$pass"
    fi
    docker run --rm --user "$(id -u):$(id -g)" -v "$DIR:/out" "$IMAGE" \
        mosquitto_passwd -b /out/passwd "$user" "$pass" >/dev/null 2>&1
    if [ -n "$said" ]; then printf '%-18s %s   (generated — shown once)\n' "$user" "$said"
    else printf '%-18s (from the environment)\n' "$user"; fi
}

if [ -e "$DIR/passwd" ]; then
    echo "ℹ️  $DIR/passwd exists and is kept (delete it to re-mint); refreshing the acl only."
else
    # 0600 from birth: mosquitto_passwd warns on a world-readable one.
    ( umask 077; : > "$DIR/passwd" )
    mint apkaudio-operator "${APK_MQTT_OPERATOR_PASSWORD:-}"
    mint apkaudio-machine  "${APK_MQTT_MACHINE_PASSWORD:-}"
fi
# rm first: a previous mint left it 1883-owned 0600, which this user cannot overwrite.
rm -f "$DIR/acl"
cp "$HERE/acl.local" "$DIR/acl"
own_by_broker "$DIR" passwd acl || exit $?
echo "✅ $DIR/passwd and $DIR/acl"
