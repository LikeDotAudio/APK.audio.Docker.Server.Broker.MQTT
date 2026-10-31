#!/usr/bin/env bash
# Part of the APK.audio project — http://APK.audio — made by Anthony Kuzub
# MIT Licence. Full text in LICENSE at the root.
# Prove acl.local + mosquitto_local_operator.conf on a THROWAWAY broker (PLAN-3394.01).
#     ./SRC/test_operator_acl.sh [port]        # default 18830; never 1883
# Never touches Broker-Mosquitto: it starts its own container on another port
# with a temp password file and acl (minted as the bench mints them: owner
# 1883, mode 0600), and removes both on exit.
# What it proves, each line a pass/fail:
#   1  anonymous publish + subscribe on an ordinary topic still works
#   2  anonymous `#` and `APK.audio/#` subscriptions are still accepted and fed
#   3  the legacy BareMetal …/command leaf (no outgoing/) is still anonymous
#   4  an anonymous publish to a machine command is dropped
#   5  the operator's publish to a machine command is delivered
#   6  apkaudio-machine hears it; an anonymous `#` reader does not
#   7  a wrong password is refused at connect
#   8  the healthcheck's anonymous $SYS read works
#   9  acl.local denies exactly contracts' acl_deny list
#  10  an anonymous docker/request is not delivered to DockTor (2026-10-30 audit)
#  11  apkaudio-docker-engine's docker/request reaches apkaudio-docktor
#  12  apkaudio-docktor's reply reaches the engine; an anonymous # reader hears neither
#  13  an anonymous forged reply never reaches the engine
#  14  the operator cannot publish a docker/request either
#  15  apkaudio-baremetal-launcher's docker/request reaches DockTor, and DockTor's
#      reply on its baremetal-launcher-<host>-<pid> segment reaches it (BM-11)
#  16  apkaudio-esp32 writes under BareMetal/ESP32/<its own client id>/ and nowhere else
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT="${1:-18830}"
[ "$PORT" = 1883 ] && { echo "❌ not the live port"; exit 2; }
IMAGE="${APK_BROKER_IMAGE:-eclipse-mosquitto:2.0.22}"
NAME="apk-acl-test-$$"
TMP="$(mktemp -d)"
trap 'docker rm -f "$NAME" >/dev/null 2>&1; rm -rf "$TMP"' EXIT

OP_PASS="op-$(head -c 9 /dev/urandom | base64 | tr -d '/+=')"
MA_PASS="ma-$(head -c 9 /dev/urandom | base64 | tr -d '/+=')"
DT_PASS="dt-$(head -c 9 /dev/urandom | base64 | tr -d '/+=')"
EN_PASS="en-$(head -c 9 /dev/urandom | base64 | tr -d '/+=')"
BL_PASS="bl-$(head -c 9 /dev/urandom | base64 | tr -d '/+=')"
E3_PASS="e3-$(head -c 9 /dev/urandom | base64 | tr -d '/+=')"
APK_MQTT_OPERATOR_PASSWORD="$OP_PASS" APK_MQTT_MACHINE_PASSWORD="$MA_PASS" \
APK_MQTT_DOCKTOR_PASSWORD="$DT_PASS" APK_MQTT_DOCKER_ENGINE_PASSWORD="$EN_PASS" \
APK_MQTT_BAREMETAL_LAUNCHER_PASSWORD="$BL_PASS" APK_MQTT_ESP32_PASSWORD="$E3_PASS" \
    "$HERE/mint_operator_credentials.sh" "$TMP/operator" >/dev/null || exit 1
# The test config listens only on the test port; the rest is the real file.
sed -e "s/^listener 1883 .*/listener $PORT 0.0.0.0/" -e '/^listener 9001/,/^protocol websockets/d' \
    "$HERE/mosquitto_local_operator.conf" | sed 's#^persistence true#persistence false#' > "$TMP/mosquitto.conf"
docker run -d --name "$NAME" --network host \
    -v "$TMP/mosquitto.conf:/mosquitto/config/mosquitto.conf:ro" \
    -v "$TMP/operator:/mosquitto/operator:ro" "$IMAGE" >/dev/null || exit 1
for _ in $(seq 30); do docker exec "$NAME" mosquitto_sub -p "$PORT" -t '$SYS/broker/version' -C 1 -W 1 >/dev/null 2>&1 && break; sleep 0.3; done

pass=0; fail=0
ok()  { echo "✅ $*"; pass=$((pass+1)); }
bad() { echo "❌ $*"; fail=$((fail+1)); }
sub() { docker exec "$NAME" mosquitto_sub -p "$PORT" "$@" 2>&1; }
pub() { docker exec "$NAME" mosquitto_pub -p "$PORT" "$@" 2>&1; }
# hears <seconds> <sub args…> -- <pub args…> : did the subscriber get the message?
hears() {
    local w="$1"; shift; local sargs=() pargs=()
    while [ "$1" != "--" ]; do sargs+=("$1"); shift; done; shift; pargs=("$@")
    ( sub "${sargs[@]}" -C 1 -W "$w" > "$TMP/heard" ) & local p=$!
    sleep 0.6; pub "${pargs[@]}" >/dev/null; wait $p
    grep -q "PING-$$" "$TMP/heard"
}
CMD='APK.audio/System/BareMetal/MonitorProbes/LinuxDesktop/acltest/outgoing/command'

hears 3 -t 'APK.audio/System/Protocols/test/incoming/state' -- -t 'APK.audio/System/Protocols/test/incoming/state' -m "PING-$$" \
    && ok "1 anonymous publish/subscribe on an ordinary topic" || bad "1 anonymous ordinary topic"
hears 3 -t '#' -- -t 'APK.audio/Gui/acltest' -m "PING-$$" && ok "2a anonymous # is fed" || bad "2a anonymous #"
hears 3 -t 'APK.audio/#' -- -t 'APK.audio/System/BareMetal/MonitorProbes/LinuxDesktop/acltest/telemetry' -m "PING-$$" \
    && ok "2b anonymous APK.audio/# is fed (BareMetal telemetry)" || bad "2b anonymous APK.audio/#"
hears 3 -t 'APK.audio/System/BareMetal/HAL_Fader/command' -- -t 'APK.audio/System/BareMetal/HAL_Fader/command' -m "PING-$$" \
    && ok "3 legacy BareMetal …/command (no outgoing/) still anonymous" || bad "3 legacy command leaf"
hears 2 -t "$CMD" -u apkaudio-operator -P "$OP_PASS" -- -t "$CMD" -m "PING-$$" \
    && bad "4 an ANONYMOUS machine command was delivered" || ok "4 anonymous machine command dropped"
hears 3 -t "$CMD" -u apkaudio-machine -P "$MA_PASS" -- -t "$CMD" -m "PING-$$" -u apkaudio-operator -P "$OP_PASS" \
    && ok "5+6a operator's machine command delivered to apkaudio-machine" || bad "5 operator machine command"
hears 2 -t '#' -- -t "$CMD" -m "PING-$$" -u apkaudio-operator -P "$OP_PASS" \
    && bad "6b an anonymous # reader heard a machine command" || ok "6b anonymous # does not hear machine commands"
out="$(pub -t 'APK.audio/x' -m x -u apkaudio-operator -P wrong)"
echo "$out" | grep -qi "not authori\|refused\|bad user" && ok "7 wrong password refused ($out)" || bad "7 wrong password: $out"
sub -t '$SYS/broker/version' -C 1 -W 3 | grep -q mosquitto && ok "8 anonymous \$SYS read (healthcheck)" || bad "8 \$SYS"
want="$(python3 -c "import sys; sys.path.insert(0, '$HERE/../../../../contracts/python'); from apkaudio_contracts.machine_command import acl_deny_patterns as p; print('\n'.join(p()))" 2>/dev/null)"
have="$(awk '/^user /{exit} /^topic deny .*outgoing\/command$/{print $3}' "$HERE/acl.local")"
[ -n "$want" ] && [ "$want" = "$have" ] && ok "9 acl.local denies exactly contracts' acl_deny_patterns()" || bad "9 acl.local deny list != contracts"
REQ='APK.audio/System/ContainerManager/docker/request'
REP='APK.audio/System/ContainerManager/docker/reply/apk-discovery-engine-docker-acltest'
DT=(-u apkaudio-docktor -P "$DT_PASS"); EN=(-u apkaudio-docker-engine -P "$EN_PASS")
hears 2 -t "$REQ" "${DT[@]}" -- -t "$REQ" -m "PING-$$" \
    && bad "10 an ANONYMOUS docker/request reached DockTor" || ok "10 anonymous docker/request dropped"
hears 3 -t "$REQ" "${DT[@]}" -- -t "$REQ" -m "PING-$$" "${EN[@]}" \
    && ok "11 engine's docker/request reaches apkaudio-docktor" || bad "11 engine docker/request"
hears 3 -t "$REP" "${EN[@]}" -- -t "$REP" -m "PING-$$" "${DT[@]}" \
    && ok "12a DockTor's reply reaches the engine" || bad "12a docktor reply"
hears 2 -t '#' -- -t "$REQ" -m "PING-$$" "${EN[@]}" \
    && bad "12b an anonymous # reader heard a docker/request" || ok "12b anonymous # does not hear docker requests"
hears 2 -t "$REP" "${EN[@]}" -- -t "$REP" -m "PING-$$" \
    && bad "13 an anonymous FORGED reply reached the engine" || ok "13 anonymous forged reply dropped"
hears 2 -t "$REQ" "${DT[@]}" -- -t "$REQ" -m "PING-$$" -u apkaudio-operator -P "$OP_PASS" \
    && bad "14 the operator's docker/request reached DockTor" || ok "14 operator cannot drive the docker bus"
BL=(-u apkaudio-baremetal-launcher -P "$BL_PASS")
BLREP='APK.audio/System/ContainerManager/docker/reply/baremetal-launcher-acltest-1'
hears 3 -t "$REQ" "${DT[@]}" -- -t "$REQ" -m "PING-$$" "${BL[@]}" \
    && ok "15a launcher's docker/request reaches apkaudio-docktor" || bad "15a launcher docker/request"
hears 3 -t "$BLREP" "${BL[@]}" -- -t "$BLREP" -m "PING-$$" "${DT[@]}" \
    && ok "15b DockTor's reply reaches the launcher" || bad "15b launcher reply"
hears 2 -t "$BLREP" "${BL[@]}" -- -t "$BLREP" -m "PING-$$" \
    && bad "15c an anonymous forged reply reached the launcher" || ok "15c anonymous forged launcher reply dropped"
E3=(-u apkaudio-esp32 -P "$E3_PASS" -i esp32-node-7)
OWN='APK.audio/System/BareMetal/ESP32/esp32-node-7/telemetry'
hears 3 -t "$OWN" -- -t "$OWN" -m "PING-$$" "${E3[@]}" \
    && ok "16a the ESP32 writes under its own client id" || bad "16a ESP32 own subtree"
hears 2 -t 'APK.audio/System/BareMetal/ESP32/esp32-node-8/telemetry' -- \
    -t 'APK.audio/System/BareMetal/ESP32/esp32-node-8/telemetry' -m "PING-$$" "${E3[@]}" \
    && bad "16b the ESP32 wrote under ANOTHER board's id" || ok "16b the ESP32 cannot write under another board's id"
hears 2 -t 'APK.audio/Gui/acltest' -- -t 'APK.audio/Gui/acltest' -m "PING-$$" "${E3[@]}" \
    && bad "16c the ESP32 wrote outside its subtree" || ok "16c the ESP32 cannot write outside its subtree"
hears 2 -t "$REQ" "${DT[@]}" -- -t "$REQ" -m "PING-$$" "${E3[@]}" \
    && bad "16d the ESP32 reached the docker bus" || ok "16d the ESP32 cannot drive the docker bus"
docker logs "$NAME" 2>&1 | grep -iE "warn|error" | sed 's/^/   broker: /'
echo "— $pass passed, $fail failed (throwaway broker $NAME on :$PORT, $(docker exec "$NAME" mosquitto -h 2>/dev/null | head -1))"
[ "$fail" -eq 0 ]
