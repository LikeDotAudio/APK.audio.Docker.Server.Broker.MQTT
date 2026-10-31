#!/usr/bin/env bash
# Part of the APK.audio project — http://APK.audio — made by Anthony Kuzub
# MIT Licence. Full text in LICENSE at the root.
# Mint the live broker's operator files: SRC/operator/passwd and SRC/operator/acl
# (a copy of acl.local), both the broker's own — owner 1883, mode 0600 (PLAN-3394.01).
#     APK_MQTT_OPERATOR_PASSWORD=… APK_MQTT_MACHINE_PASSWORD=… ./SRC/mint_operator_credentials.sh
#     ./SRC/mint_operator_credentials.sh            # unset ones are generated and printed ONCE
#     ./SRC/mint_operator_credentials.sh <dir>      # anywhere else (the ACL test uses a temp dir)
# Six identities, the six acl.local names:
#   apkaudio-operator       the shell (Portal-OsApi) — the only writer of machine commands
#   apkaudio-machine        a machine agent's ear — may hear a command, nothing else
#   apkaudio-docktor        DockTor's docker-bus client — hears docker/request, answers on reply/#
#   apkaudio-docker-engine  the discovery engine's launcher — asks docker/request, hears reply/#
#   apkaudio-baremetal-launcher  NODE.BareMetal's instrument launcher — the same, for instruments
#   apkaudio-esp32          an ESP32 board — writes only under BareMetal/ESP32/<its client id>/
# Give the same values to the processes that use them, from the environment
# and never from a config.ini (those are published to the bus retained):
#   Portal-OsApi        APK_MQTT_OPERATOR_USERNAME=apkaudio-operator APK_MQTT_OPERATOR_PASSWORD=…
#   PLUGIN.MACHINE APK_MACHINE_MQTT_USERNAME=apkaudio-machine  APK_MACHINE_MQTT_PASSWORD=…
#   DockTor             APK_DOCKTOR_MQTT_USERNAME=apkaudio-docktor APK_DOCKTOR_MQTT_PASSWORD=…
#   APK-Discovery-Engine APK_DOCKER_BUS_MQTT_USERNAME=apkaudio-docker-engine APK_DOCKER_BUS_MQTT_PASSWORD=…
#   Node-BareMetal      APK_LAUNCHER_MQTT_USERNAME=apkaudio-baremetal-launcher APK_LAUNCHER_MQTT_PASSWORD=…
# NOTHING HERE GOES IN GIT: SRC/operator/ is gitignored. An existing passwd is
# never overwritten — delete it to re-mint; run again with it in place and the
# acl is refreshed from acl.local (the broker reads it at start or SIGHUP) and
# any identity the passwd does not hold yet is ADDED (a bench minted before the
# docker-bus identities existed gains them without losing the other two).
# mosquitto_passwd runs from the broker image, so the host needs only docker.
# THE ACL IS A COPY, NOT A MOUNT OF acl.local: mosquitto wants its acl owned by
# its own uid and not world readable (LOOSE-mosquitto21-perms), and a file in
# git cannot be that and stay editable. own_by_broker.sh says how, and what it
# prints when it cannot (no root and no docker): two sudo lines, exit 3.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR="${1:-$HERE/operator}"
IMAGE="${APK_BROKER_IMAGE:-eclipse-mosquitto:2.0.22}"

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
    if [ -n "$said" ]; then printf '%-24s %s   (generated — shown once)\n' "$user" "$said"
    else printf '%-24s (from the environment)\n' "$user"; fi
}

# <user> <environment variable carrying its password>
IDENTITIES=(
    "apkaudio-operator APK_MQTT_OPERATOR_PASSWORD"
    "apkaudio-machine APK_MQTT_MACHINE_PASSWORD"
    "apkaudio-docktor APK_MQTT_DOCKTOR_PASSWORD"
    "apkaudio-docker-engine APK_MQTT_DOCKER_ENGINE_PASSWORD"
    "apkaudio-baremetal-launcher APK_MQTT_BAREMETAL_LAUNCHER_PASSWORD"
    "apkaudio-esp32 APK_MQTT_ESP32_PASSWORD"
)

if [ -e "$DIR/passwd" ]; then
    echo "ℹ️  $DIR/passwd exists and is kept (delete it to re-mint); refreshing the acl, adding missing identities."
    # The kept file is the broker's own (1883, 0600), so it is read and
    # extended as root inside the broker image, never on the host.
    held="$(docker run --rm --user 0:0 --entrypoint /bin/sh -v "$DIR:/out" "$IMAGE" \
                -c 'cut -d: -f1 /out/passwd' 2>/dev/null || true)"
    for row in "${IDENTITIES[@]}"; do
        set -- $row
        grep -qx "$1" <<<"$held" && continue
        pass="${!2:-}"; said=""
        [ -n "$pass" ] || { pass="$(head -c 18 /dev/urandom | base64 | tr -d '/+=')"; said="$pass"; }
        docker run --rm --user 0:0 -v "$DIR:/out" "$IMAGE" \
            mosquitto_passwd -b /out/passwd "$1" "$pass" >/dev/null 2>&1
        if [ -n "$said" ]; then printf '%-24s %s   (added, generated — shown once)\n' "$1" "$said"
        else printf '%-24s (added, from the environment)\n' "$1"; fi
    done
else
    # 0600 from birth: mosquitto_passwd warns on a world-readable one.
    ( umask 077; : > "$DIR/passwd" )
    for row in "${IDENTITIES[@]}"; do
        set -- $row
        mint "$1" "${!2:-}"
    done
fi
# rm first: a previous mint left it 1883-owned 0600, which this user cannot overwrite.
rm -f "$DIR/acl"
cp "$HERE/acl.local" "$DIR/acl"
own_by_broker "$DIR" passwd acl || exit $?
echo "✅ $DIR/passwd and $DIR/acl"
