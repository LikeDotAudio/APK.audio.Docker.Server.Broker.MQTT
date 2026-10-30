# Delivery — DATABUS.Broker.MQTT

| | |
|---|---|
| **Built by** | `Broker-Mosquitto`: nothing — `eclipse-mosquitto:2.0` is pulled. `Broker-SqlCapture`: `docker compose … build` from the APK.audio root (`context: ../../../..`), image `broker-sqlcapture:local`, Rust 1.94 build stage, `cargo build --locked --bin sql-capture`. |
| **Bakes from other repos** | `contracts/rust` and `contracts/tokens` (root), `DISCOVERY.Engine/SRC/RUNNER` + its workspace `Cargo.toml` (`apk-plugin-runner`), `PLUGIN.SQL/SRC` (which names the runner and contracts from APK.plugin.SDK by tag; the cargo line's two `--config patch…` point them back at the copied paths, so the build never fetches GitHub). An edit there needs a rebuild of this stack. |
| **Tested by** | `docker compose config -q` on every file in `Docker/`; the broker's healthcheck; `mqtt_tester.py` against the live bus. The capture's Rust tests live in PLUGIN.SQL. Smoke: [SMOKE.md](../🧩Manual%20and%20Artifacts/SMOKE.md). |
| **Started by** | DockTor (`ensure_broker`: `up -d --no-deps --no-build mosquitto`, then the stack-mates), `WEB.Frontend-Assets/SRC/launcher/launch.py` (portal-broker file, plus the host overlay on host networking), or compose by hand. |
| **Lands at** | `127.0.0.1:1883`, `127.0.0.1:9001` on the bench host; `/mqtt` through the gateway at `https://apk.local/mqtt`; rows in `bus_delta` in the SQL cluster. Volume `apk-audio-mqtt_broker-data`. |
| **Source** | https://github.com/LikeDotAudio/APK.audio.Docker.Server.Broker.MQTT.git, a submodule of APK.audio at `PODS/POD.databus/`; pushed by the root's `.apk.scripts/deploy_all.py`. |

## Not automated

- No CI and no registry; images are local.
- Broker credentials for the authenticated config are minted per bench by `SRC/mint_broker_credentials.sh` into `SRC/broker/` (gitignored); the host overlay binds that folder at `/broker` and refuses to start without it.
- The public bridge is opt-in by adding the overlay by hand.
- A config edit reaches the running broker only by a restart, which DockTor will not do to a protected container on its own.
