# Smoke test — DATABUS.Broker.MQTT

Is `DATABUS.Broker.MQTT` deployed? Written by `.apk.scripts/smoke.py` from the module's own shape; what each check means is in that script's header.

← [Wiki home](../README.md)

**✅ PASS** — 3/3 checks, since 2026-10-30 12:51 EDT

| Check | Target | Result | Detail |
|---|---|---|---|
| pushed | [APK.audio.Docker.Server.Broker.MQTT](https://github.com/LikeDotAudio/APK.audio.Docker.Server.Broker.MQTT.git) | ✅ | HEAD is on origin |
| container | `Broker-Mosquitto` | ✅ | running, healthy |
| container | `Broker-SqlCapture` | ✅ | running |

Re-run: `python3 .apk.scripts/smoke.py PODS/POD.databus/DATABUS.Broker.MQTT`

<!-- smoke:sig 69ce551d0d4c since 2026-10-30 12:51 EDT -->
