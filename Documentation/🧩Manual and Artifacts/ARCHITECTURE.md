# Architecture — DATABUS.Broker.MQTT

The house broker (`Broker-Mosquitto`) and the bus-to-SQL recorder beside it (`Broker-SqlCapture`). Every broker config
in the ecosystem lives in `SRC/`.

## Use

```sh
# the bus alone
docker compose -f 'PODS/POD.databus/DATABUS.Broker.MQTT/Docker/docker-compose.yml' up -d
# the whole web tier on one project (gateway, web-static, os-api, heartbeat, this)
docker compose -f 'PODS/POD.databus/DATABUS.Broker.MQTT/Docker/docker-compose.portal-broker.yml' up -d
# watch it
mosquitto_sub -h 127.0.0.1 -t 'APK.audio/#' -v
python3 'PODS/POD.databus/DATABUS.Broker.MQTT/Documentation/🤝Standards and Protocols/Protocols/mqtt/mqtt_tester.py' --topic 'APK.audio/#'
```

Needs first: external volume `apk-audio-logs`; for the capture, `sql-proxy` from DATABASE.server.SQL (same `apk-audio`
project). DockTor starts the broker alone and first (`ensure_broker`), then the capture.

## Containers (project `apk-audio`)

| Container | Service | Image | Notes |
|---|---|---|---|
| `Broker-Mosquitto` | `mosquitto` | `broker-mosquitto:local` | config `SRC/mosquitto_local.conf` baked in by `Docker/Dockerfile.broker`; `127.0.0.1:1883` MQTT, `127.0.0.1:9001` WebSockets; aliases `mqtt broker mosquitto Storage-Broker Portal-Broker`; healthcheck `mosquitto_sub $SYS/# -C 1 -W 3` |
| `Broker-SqlCapture` | `sql-capture` | `broker-sqlcapture:local` (`Docker/Dockerfile`, repo-root context) | `sql-capture --config /app/config.ini --host ${BROKER_HOST:-mqtt} --port 1883 --bus local`; waits for the broker healthy; writes to `${APK_SQL_HOST:-sql-proxy}:3306` |

## Data flow

```
agents, plugins, DockTor ──1883──┐
browser ──/mqtt (gateway)──9001──┼─▶ Broker-Mosquitto ──APK.audio/#──▶ Broker-SqlCapture ──▶ sql-proxy:3306
host tools ──127.0.0.1──────────┘          │                         (DeltaEngine: a row per CHANGE)
                                           └─(opt-in bridge, out only)─▶ test.mosquitto.org:1883
```

## Files

| Path | Role |
|---|---|
| `Docker/docker-compose.yml` | the two services |
| `Docker/docker-compose.portal-broker.yml` | `include:`s WEB.Traffic-Router, WEB.Frontend-Assets, WEB.OsApi, CLOCK.Heartbeat and this file; used by `launch.py` |
| `Docker/docker-compose.portal-broker.host.yml` | host-networking overlay: broker on the host stack with `SRC/mosquitto.conf` and `SRC/broker/` (passwd + acl, minted by `SRC/mint_broker_credentials.sh`, owner 1883 mode 0600) at `/broker` |
| `Docker/public-bridge.broker-mosquitto.yml` | opt-in: swaps the config for `mosquitto_public_bridge_entry.conf` (`include_dir conf.d`) + bench config + bridge |
| `Docker/Dockerfile` | multi-stage Rust build of `sql-capture` from `PLUGIN.SQL/SRC` (own workspace, `--locked`) |
| `Docker/Dockerfile.broker` | mosquitto with `mosquitto_local.conf` baked in — the broker's image, built by the compose file |
| `SRC/mosquitto_local.conf` | the live config: `0.0.0.0` listeners, anonymous, persistence, unbounded queues |
| `SRC/mosquitto.conf`, `SRC/acl.example` | the authenticated version and its per-role ACL |
| `Docker/docker-compose.operator.yml`, `SRC/mosquitto_local_operator.conf`, `SRC/acl.local` | the live broker with the operator role: anonymous unchanged except the machine command leaf, which only `apkaudio-operator` writes (PLAN-3394.01), and the Docker bus `System/ContainerManager/docker/{request,reply/#}`, which only `apkaudio-docker-engine` and `apkaudio-baremetal-launcher` (ask) and `apkaudio-docktor` (answers) may touch (2026-10-30 audit); `SRC/mint_operator_credentials.sh` mints `SRC/operator/passwd` and copies `acl.local` to `SRC/operator/acl`, both handed to the broker's uid 1883 mode 0600 by `SRC/own_by_broker.sh` (a container chown without root; two printed `sudo` lines when even that fails), `SRC/test_operator_acl.sh` proves it on a throwaway broker |
| `SRC/mosquitto_container.conf` | retired: bound and baked by nothing; kept until `launch.py` stops listing it |
| `SRC/mosquitto_public_bridge*.conf` | the bridge and its include entry |
| `Documentation/CONTRACTS.md` | what this stack puts on the bus |
