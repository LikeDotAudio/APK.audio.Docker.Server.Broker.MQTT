# Contract Bindings — `DATABUS.Broker.MQTT`

Part of the **APK.audio** contracts framework (`contracts/` at the APK.audio repository root:
`@apkaudio/contracts` for TypeScript, `apkaudio-contracts` for Rust, `apkaudio_contracts` for Python).

The full contract page is [🤝Standards and Protocols/CONTRACTS.md](%F0%9F%A4%9DStandards%20and%20Protocols/CONTRACTS.md). This page is the short statement.

---

## The broker carries every contract; it owns none

`Broker-Mosquitto` is transport. It does not publish under `APK.audio/…` and has no
`System/Protocols/DATABUS.Broker.MQTT/…` mailbox. What it guarantees is the wire:

| | |
|---|---|
| MQTT | `127.0.0.1:1883` on the host; `mqtt` / `broker` / `mosquitto` / `Storage-Broker` / `Portal-Broker` on `apk-audio_default` |
| WebSockets | `127.0.0.1:9001` |
| Auth | anonymous (`SRC/mosquitto_local.conf`); the authenticated shape is `SRC/mosquitto.conf` + `SRC/acl.example` |
| Retained | persisted to the `apk-audio-mqtt_broker-data` volume |
| Health | `$SYS/#` answers within 3 s (the compose healthcheck) |

## `Broker-SqlCapture` — what the recorder reads and writes

Its topics come from `PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC/config.ini` and `src/agent.rs`:

| Direction | Topic | Retain | What |
|---|---|---|---|
| subscribes | `APK.audio/#` (`topic_listen`) | — | everything, minus `topic_ignore`: `APK.audio/System/Protocols/sql/#`, `APK.audio/Gui/Sql/#`, `$SYS/#`, `APK.audio/+/monitor/in`, `APK.audio/System/Gui/Discovered/#`, `APK.audio/System/Census/#` |
| publishes | `APK.audio/Gui/Sql/Status/{Vendor,Host,Port,Database,Connected,SessionGuid,Enable}` | yes | connection state |
| publishes | `APK.audio/Gui/Sql/Capture/{Observed,Written,Suppressed,TopicsHeld,PendingBatch,LastWriteAt,Recent}` | yes | capture counters |
| publishes | `APK.audio/System/Protocols/sql/pub` (`topic_publish`) | yes | the same counters as one JSON object |

The rows it writes follow the delta-capture schema owned by `NODE.BareMetal`
(`SRC/Core/DATABASE.schema.SQL/schema/delta-capture.mariadb.sql`), through `sql-proxy:3306`.

## Public bridge (opt-in)

With `Docker/public-bridge.broker-mosquitto.yml`, some topics are bridged **out** over TLS to `broker.emqx.io:8883`.
The table of topics is on the full contract page.

## Validation

The contracts validator runs from the repository root: `npm --prefix contracts run validate`.
