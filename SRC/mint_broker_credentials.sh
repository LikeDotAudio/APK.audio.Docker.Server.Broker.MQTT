#!/usr/bin/env bash
# Part of the APK.audio project — http://APK.audio — made by Anthony Kuzub
# MIT Licence. Full text in LICENSE at the root.
# Mint the authenticated broker's two files: SRC/broker/passwd and SRC/broker/acl.
#     ./SRC/mint_broker_credentials.sh            # into SRC/broker/ beside this script
#     ./SRC/mint_broker_credentials.sh <dir>      # anywhere else
# mosquitto.conf names `password_file broker/passwd` and `acl_file broker/acl`,
# relative to mosquitto's working directory, which is `/` in eclipse-mosquitto:2.0;
# docker-compose.portal-broker.host.yml binds SRC/broker/ at /broker so both
# resolve. NEITHER FILE IS IN GIT (SRC/broker/ is gitignored).
# The four identities are the ones acl.example is written against. A password
# is generated per identity and printed ONCE; nothing else keeps it.
# mosquitto_passwd runs from the broker image, so the host needs only docker.
# An existing passwd is never overwritten: delete it first to re-mint.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR="${1:-$HERE/broker}"
IMAGE="${APK_BROKER_IMAGE:-eclipse-mosquitto:2.0}"
USERS=(apkaudio-agent apkaudio-ui apkaudio-operator apkaudio-machine)

mkdir -p "$DIR"
DIR="$(cd "$DIR" && pwd)"

if [ -e "$DIR/passwd" ]; then
    echo "❌ $DIR/passwd exists; delete it to re-mint." >&2
    exit 1
fi

[ -e "$DIR/acl" ] || cp "$HERE/acl.example" "$DIR/acl"

: > "$DIR/passwd"
for user in "${USERS[@]}"; do
    pass="$(head -c 18 /dev/urandom | base64 | tr -d '/+=')"
    docker run --rm --user "$(id -u):$(id -g)" -v "$DIR:/broker" "$IMAGE" \
        mosquitto_passwd -b /broker/passwd "$user" "$pass"
    printf '%-18s %s\n' "$user" "$pass"
done
# Readable by the container's mosquitto user, which is not the host user.
chmod 0644 "$DIR/passwd" "$DIR/acl"
echo "✅ $DIR/passwd and $DIR/acl — set APK_MQTT_USERNAME/APK_MQTT_PASSWORD for the agents."
