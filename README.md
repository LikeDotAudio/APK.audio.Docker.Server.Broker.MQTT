# 📡 DATABUS.Broker.MQTT — the house broker, and the capture that records it

**Documentation:** [Manual](Documentation/%F0%9F%A7%A9Manual%20and%20Artifacts/MANUAL.md) · [Contracts](Documentation/%F0%9F%A4%9DStandards%20and%20Protocols/CONTRACTS.md) · [Character](Documentation/%F0%9F%8F%9BPhilosophy/CHARACTER.md) · [Ideas](Documentation/%F0%9F%92%A1Notes%20and%20Ideas/DEVELOPMENT-IDEAS.md)

The one MQTT broker every agent, plugin, the discovery engine, DockTor and the browser shell talk over
(`Broker-Mosquitto`), and beside it `Broker-SqlCapture`, which subscribes to `APK.audio/#` and writes every
topic **change** into the SQL delta capture. Every broker config in the ecosystem lives in `SRC/`.
The wiki — principles, architecture, delivery — is in [Documentation/](Documentation/README.md).

| | |
|---|---|
| **Family** | DATABUS — what moves |
| **Category** | Message broker (eclipse-mosquitto 2.0) + bus-to-SQL recorder (Rust, `apkaudio-sql` → `sql-capture`) |
| **Pipeline Stage** | Transport — between every publisher and every subscriber; the capture feeds Storage (`DATABASE.server.SQL`) |
| **Web Portal Entry** | None of its own. Browsers reach the bus as WebSockets on `127.0.0.1:9001`, or through the gateway's `/mqtt` |
| **Compose project** | `apk-audio` |
| **Pod** | `PODS/POD.databus/` |

## What runs (`Docker/docker-compose.yml`)

| Container | What it is |
|---|---|
| `Broker-Mosquitto` | Service `mosquitto`, image `broker-mosquitto:local` (built from `Docker/Dockerfile.broker`), config `SRC/mosquitto_local.conf` **baked in** — edit it, then rebuild. Ports `127.0.0.1:1883` (MQTT) and `127.0.0.1:9001` (WebSockets). Network aliases `mqtt`, `broker`, `mosquitto`, `Storage-Broker`, `Portal-Broker`. `restart: always`, label `apk.audio.protected=true` |
| `Broker-SqlCapture` | Service `sql-capture`, image `broker-sqlcapture:local` built by **PLUGIN.SQL's own** `Docker/Dockerfile` with `PLUGIN.SQL/SRC` as the whole context (`--locked` against the `sdk-v0.7` tags its Cargo.lock records); config `PLUGIN.SQL/SRC/config.ini` at `/app/config.ini`. This stack hosts it and builds nothing of another repo's. Runs `--host ${BROKER_HOST:-mqtt} --port ${BROKER_PORT:-1883} --bus ${BUS_LABEL:-local}` and writes to `${APK_SQL_HOST:-sql-proxy}:3306` |

**Protected.** DockTor never stops or removes `Broker-Mosquitto`; `ensure_broker` in
`PODS/POD.manager/MANAGER.Docktor/K8/_common.sh` brings it up first and alone (`up -d --no-deps --no-build mosquitto`, with `-f Docker/docker-compose.operator.yml` added once `SRC/operator/` holds a minted passwd and acl),
and stack verbs walk this stack in two halves so a failed capture build cannot hold the bus down.

## Other files

| Path | What |
|---|---|
| `Docker/docker-compose.portal-broker.yml` | "The documented way to start the system": `include:`s WEB.Traffic-Router, WEB.Frontend-Assets, WEB.OsApi, CLOCK.Heartbeat and this stack's `docker-compose.yml` into one `apk-audio` project. Started by `PODS/POD.THIN/WEB.Frontend-Assets/SRC/launcher/launch.py` |
| `Docker/docker-compose.portal-broker.host.yml` | Host-networking overlay (multicast/mDNS do not cross a bridge) |
| `Docker/docker-compose.operator.yml` | Opt-in overlay (PLAN-3394.01): the live broker with the operator role — `SRC/mosquitto_local_operator.conf` + minted `SRC/operator/passwd` and `SRC/operator/acl` (the mint's copy of `SRC/acl.local`, both owner 1883 mode 0600, as mosquitto wants — `SRC/own_by_broker.sh`); anonymous keeps every topic but the machine command leaf (`…/BareMetal/…/outgoing/command`), which only `apkaudio-operator` may write, and the Docker bus (`ContainerManager/docker/request` + `…/reply/#`), which only `apkaudio-docker-engine` and `apkaudio-baremetal-launcher` (NODE.BareMetal's instrument launcher) may ask and `apkaudio-docktor` may answer. Mint with `SRC/mint_operator_credentials.sh`; prove with `SRC/test_operator_acl.sh` (throwaway broker) |
| `Docker/public-bridge.broker-mosquitto.yml` | Opt-in overlay: swaps the config for `SRC/mosquitto_public_bridge_entry.conf` + `conf.d/` with the bridge to `broker.emqx.io` (TLS) |
| `SRC/check.sh` | Every check here, one command: compose config, bash -n, config-variant drift, the pinned base tag, and `SRC/test_operator_acl.sh` (`--static` skips the throwaway broker) |
| `Docker/Dockerfile.broker` | The broker image: `eclipse-mosquitto:2.0.22` (pinned) with `mosquitto_local.conf` baked in (context `SRC/`), built by the compose file and by DockTor's `ensure_broker` when missing |
| `SRC/mosquitto_local.conf` | The live config: listeners `1883`/`9001` on `0.0.0.0`, `allow_anonymous true`, persistence, unbounded queues |
| `SRC/mosquitto.conf` + `SRC/acl.example` | The worked authenticated version: `allow_anonymous false`, `password_file`, `acl_file`, per-role ACL (`apkaudio-agent`, `-ui`, `-operator`, `-machine`) |
| `SRC/mosquitto_public_bridge.conf` | What crosses to the public broker (`out` only: `System/Agents/#`, `System/Missions/#`, `System/ContainerManager/#`, and retained `System/Gui/Panels/#` and `Discovery/_engine/setup/#`) and why |
| `Documentation/🤝Standards and Protocols/Protocols/mqtt/mqtt_tester.py` | Subscribe and print; self-contained (`--broker`/`--port`, else `APK_MQTT_HOST`/`APK_MQTT_PORT`, else `127.0.0.1:1883`; `APK_MQTT_USERNAME`/`PASSWORD` when set) |

## Run

```sh
docker compose -f 'PODS/POD.databus/DATABUS.Broker.MQTT/Docker/docker-compose.yml' up -d --build
mosquitto_sub -h 127.0.0.1 -t 'APK.audio/#' -v
```

Needs the external volume `apk-audio-logs` first, and `sql-proxy` (from `DATABASE.server.SQL`, same project)
for the capture. Editing `SRC/mosquitto_local.conf` needs a rebuild of `broker-mosquitto:local` (it is baked).

```sh
python3 'PODS/POD.databus/DATABUS.Broker.MQTT/Documentation/🤝Standards and Protocols/Protocols/mqtt/mqtt_tester.py' --topic 'APK.audio/#'
```

### Testing

`SRC/check.sh` (measured 2026-10-30: 0 failed) — `docker compose config -q` for every file in `Docker/`,
`bash -n` on every script, the operator variant held to `mosquitto_local.conf` + its two security lines, the
pinned base tag shared by every script, and `SRC/test_operator_acl.sh` (16 checks on a throwaway broker on
:18830, never the live one: anonymous traffic, machine commands, and the Docker bus identities).
`mqtt_tester.py --timeout 2` printed 3059 messages from the live broker. The capture's Rust code is tested in
`PLUGIN.SQL`.

## Philosophy

What this stack actually does, and where:

- **One bus.** A single broker for the bench; the old broker names are kept as aliases so nothing that dials
  `Storage-Broker:1883` or `mqtt` breaks — `Docker/docker-compose.yml` `networks.default.aliases`.
- **The bus is protected infrastructure.** `restart: always` plus the `apk.audio.protected` label that DockTor's
  `is_protected_container` reads — compose `mosquitto`, `MANAGER.Docktor/K8/_common.sh`.
- **Anonymous and loopback are a pair.** The live config allows anonymous on `0.0.0.0` inside the container,
  so both published ports are `127.0.0.1` only; widening means `mosquitto.conf` + `acl.example` together —
  compose SECURITY note, `SRC/mosquitto.conf`.
- **Local by default; the public bridge is opt-in and outbound-only.** No overlay, no bridge; with it, status
  families cross unretained, device panels and setups cross retained, and nothing comes in — `SRC/mosquitto_public_bridge.conf`.
- **Record changes, not samples.** The capture's DeltaEngine writes a row only when a value changed, and
  ignores its own and noisy families (`topic_ignore` in `PLUGIN.SQL/SRC/config.ini`).
- **Secrets never ride the bus.** `APK_SQL_*` come from the environment, never `config.ini`, because
  `apk-plugin-runner` publishes that file retained — compose `sql-capture.environment`.
- **Pass the config, never default it.** `--config /app/config.ini` is explicit because the binary's compiled
  default path does not exist in the runtime image and a missing config exits 0 having done nothing —
  compose `sql-capture.command`.
- **The database is not in this stack.** The capture writes through `sql-proxy`; one timeline, one owner —
  compose footer.
- **State lives in a volume pinned by `name:`** (Dockers law 7): `apk-audio-mqtt_broker-data`.

## Roadmap

No plans live here. Open work for this stack is on the ecosystem roadmap,
`Documentation/🛣Roadmap/roadmap.htm` in the APK.audio repository.

<!-- wiki:smoke -->
**Smoke test** — ✅ PASS 3/3 since 2026-10-30 12:51 EDT — [results](Documentation/%F0%9F%A7%A9Manual%20and%20Artifacts/SMOKE.md)
<!-- /wiki:smoke -->
