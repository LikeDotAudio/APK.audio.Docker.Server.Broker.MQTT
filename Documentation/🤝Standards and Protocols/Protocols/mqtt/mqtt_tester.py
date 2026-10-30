#!/usr/bin/env python3
# Part of the APK.audio project — http://APK.audio — made by Anthony Kuzub
# MIT Licence. Free, for everyone, for ever. Full text in LICENSE at the root.
"""Real MQTT tester: subscribe to the broker and print messages (the bus itself).

    python3 'PODS/POD.databus/DATABUS.Broker.MQTT/Documentation/🤝Standards and Protocols/Protocols/mqtt/mqtt_tester.py' \
        [--topic '#'] [--timeout S] [--broker H] [--port N]

SELF-CONTAINED, ON PURPOSE. This copy used to import `_proto_util`, which lives
only beside the monorepo's own copy in the root `Documentation/🤝Standards and
Protocols/Protocols/`, so from this repository it died on ImportError before
asking anything. All it took from there was `config("mqtt")`, and no
`Protocol-mqtt/config.ini` exists, so the defaults were always what ran.

WHERE IT LOOKS: `--broker`/`--port`, else APK_MQTT_HOST / APK_MQTT_PORT (the names
the bench's other clients read), else 127.0.0.1:1883 — the native-MQTT port this
stack publishes on loopback (`Docker/docker-compose.yml`). APK_MQTT_USERNAME /
APK_MQTT_PASSWORD are sent when set, for an authenticated broker (`SRC/mosquitto.conf`).

Exit 0 when at least one message arrived, 2 when none did, 1 when it could not connect.
"""
import argparse
import os
import sys
import time


def main():
    ap = argparse.ArgumentParser(prog="mqtt_tester")
    ap.add_argument("--broker", default=os.environ.get("APK_MQTT_HOST") or "127.0.0.1")
    ap.add_argument("--port", type=int, default=int(os.environ.get("APK_MQTT_PORT") or 1883))
    ap.add_argument("--topic", default="#")
    ap.add_argument("--timeout", type=float, default=15.0)
    a = ap.parse_args()
    try:
        import paho.mqtt.client as mqtt
    except ImportError:
        print("❌ paho-mqtt not installed (pip install paho-mqtt)")
        return 1
    try:
        client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    except (AttributeError, TypeError):
        client = mqtt.Client()
    user = os.environ.get("APK_MQTT_USERNAME")
    if user:
        client.username_pw_set(user, os.environ.get("APK_MQTT_PASSWORD") or None)
    count = [0]

    def on_message(_client, _userdata, message):
        count[0] += 1
        print(f"  ⮜ {message.topic}  {message.payload.decode('utf-8', 'replace')[:300]}")

    client.on_message = on_message
    print(f"👂 [MQTT] {a.broker}:{a.port} topic '{a.topic}' for {a.timeout}s…")
    try:
        client.connect(a.broker, a.port, keepalive=max(10, int(a.timeout) + 5))
    except Exception as exc:  # noqa: BLE001 — any connect failure is the same answer
        print(f"❌ [MQTT] connect failed: {exc} (is mosquitto running?)")
        return 1
    client.subscribe(a.topic)
    client.loop_start()
    time.sleep(a.timeout)
    client.loop_stop()
    client.disconnect()
    print(f"✅ [MQTT] {count[0]} message(s).")
    return 0 if count[0] else 2


if __name__ == "__main__":
    sys.exit(main())
