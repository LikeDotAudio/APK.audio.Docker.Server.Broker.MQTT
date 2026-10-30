#!/usr/bin/env bash
# Part of the APK.audio project — http://APK.audio — made by Anthony Kuzub
# MIT Licence. Full text in LICENSE at the root.
# Mint the live broker's operator password file: SRC/operator/passwd (PLAN-3394.01).
#     APK_MQTT_OPERATOR_PASSWORD=… APK_MQTT_MACHINE_PASSWORD=… ./SRC/mint_operator_credentials.sh
#     ./SRC/mint_operator_credentials.sh            # unset ones are generated and printed ONCE
#     ./SRC/mint_operator_credentials.sh <dir>      # anywhere else (the ACL test uses a temp dir)
# Two identities, the two acl.local names:
#   apkaudio-operator  the shell (Portal-OsApi) — the only writer of machine commands
#   apkaudio-machine   a machine agent's ear — may hear a command, nothing else
# Give the same values to the processes that use them, from the environment
# and never from a config.ini (those are published to the bus retained):
#   Portal-OsApi        APK_MQTT_OPERATOR_USERNAME=apkaudio-operator APK_MQTT_OPERATOR_PASSWORD=…
#   PLUGIN.MACHINE_AGENT APK_MACHINE_MQTT_USERNAME=apkaudio-machine  APK_MACHINE_MQTT_PASSWORD=…
# NOTHING HERE GOES IN GIT: SRC/operator/ is gitignored. An existing passwd is
# never overwritten — delete it to re-mint. mosquitto_passwd runs from the
# broker image, so the host needs only docker.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR="${1:-$HERE/operator}"
IMAGE="${APK_BROKER_IMAGE:-eclipse-mosquitto:2.0}"

mkdir -p "$DIR"
DIR="$(cd "$DIR" && pwd)"
if [ -e "$DIR/passwd" ]; then
    echo "❌ $DIR/passwd exists; delete it to re-mint." >&2
    exit 1
fi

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

: > "$DIR/passwd"
mint apkaudio-operator "${APK_MQTT_OPERATOR_PASSWORD:-}"
mint apkaudio-machine  "${APK_MQTT_MACHINE_PASSWORD:-}"
# Readable by the container's mosquitto user (uid 1883), which is not the host user.
# mosquitto 2.0 WARNS that this is world readable and not its own, and still
# loads it; the image is pinned to 2.0 (docker-compose.yml). A move to 2.1+ must
# chown it to 1883 and chmod 0600 first.
chmod 0644 "$DIR/passwd"
echo "✅ $DIR/passwd"
