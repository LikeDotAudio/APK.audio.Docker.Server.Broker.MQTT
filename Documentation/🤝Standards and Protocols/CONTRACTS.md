# Contracts: DATABUS.Broker.MQTT

The broker is transport. It owns no topic tree of its own. It gives the wire, the retained store and the access rules that every other contract uses.

## Wire

| Contract | Value | Kept at |
|---|---|---|
| MQTT 3.1.1 | `127.0.0.1:1883` | `Docker/docker-compose.yml` `ports:` |
| MQTT over WebSockets | `127.0.0.1:9001` | the same |
| Names on the compose network | `mqtt`, `broker`, `mosquitto`, `Storage-Broker`, `Portal-Broker` | `Docker/docker-compose.yml:75-81` |
| Authentication (live) | anonymous | `SRC/mosquitto_local.conf` |
| Retained and queued messages | persisted in `/mosquitto/data/`, volume `apk-audio-mqtt_broker-data`; queues unlimited | `SRC/mosquitto_local.conf`; compose volumes |
| Health | a `$SYS/#` message within 3 s | compose `healthcheck` |
| Protected container | label `apk.audio.protected=true`, `restart: always` | `Docker/docker-compose.yml:52-55` |
| Self-description | `audio.apk.purpose`, `audio.apk.endpoint.1..2` | compose labels |

## Access rules (operator overlay, `SRC/acl.local`)

Anonymous clients read and write everything, except these:

- read or write of `APK.audio/System/BareMetal/.../outgoing/command` (1 to 4 levels; `SRC/acl.local:28-40`);
- any topic under `APK.audio/System/ContainerManager/docker/`.

| User | May |
|---|---|
| `apkaudio-operator` | everything except the Docker bus; the only writer of machine commands |
| `apkaudio-machine` | read machine commands |
| `apkaudio-docktor` | read `docker/request`, write `docker/reply/#` |
| `apkaudio-docker-engine`, `apkaudio-baremetal-launcher` | write `docker/request`, read `docker/reply/#` |
| `apkaudio-esp32` | write `APK.audio/System/BareMetal/ESP32/<client id>/#` only |

Anonymous clients can also read `$SYS/#`.

`SRC/acl.example` with `SRC/mosquitto.conf` is the authenticated version (`allow_anonymous false`, `max_keepalive 120`; files `broker/passwd` and `broker/acl`, `SRC/mosquitto.conf:45-95`). Its users are `apkaudio-agent`, `-ui`, `-operator`, `-machine` and the service users above.

| User (`acl.example`) | Grant |
|---|---|
| `apkaudio-agent` | read and write `APK.audio/#`, no machine commands, no Docker bus (`:37-49`) |
| `apkaudio-ui` | read `APK.audio/#`; write `APK.audio/Gui/#`, `APK.audio/System/Agents/web-<client id>`, `APK.audio/System/Protocols/visa/Device/Rescan` (`:54-73`) |
| `apkaudio-operator` | read all; write `Gui/#`, `System/Protocols/+/Device/+/+/+/Write`, machine commands (`:78-90`) |

## `Broker-SqlCapture` (configuration owned by PLUGIN.SQL)

| Direction | Topic | Retain |
|---|---|---|
| subscribe | `APK.audio/#` (`topic_listen`) | |
| ignore | `APK.audio/System/Protocols/sql/#`, `APK.audio/Gui/Sql/#`, `$SYS/#`, `APK.audio/+/monitor/in`, `APK.audio/System/Gui/Discovered/#`, `APK.audio/System/Census/#` | |
| publish | `APK.audio/Gui/Sql/Status/{field}`, `APK.audio/Gui/Sql/Capture/{field}` | yes |
| publish | `APK.audio/System/Protocols/sql/pub` | yes |

The source of these keys is `PLUGIN.SQL/SRC/config.ini`. The rows follow the delta-capture schema of `NODE.BareMetal`, through `sql-proxy:3306`.

## Environment (`sql-capture`)

The command line is `--config /app/config.ini --host --port --bus` (`Docker/docker-compose.yml:134-138`). `BROKER_HOST` (`mqtt`), `BROKER_PORT` (1883), `BUS_LABEL` (`local`), `APK_SQL_HOST` (`sql-proxy`), `APK_SQL_PORT`, `APK_SQL_DATABASE`, `APK_SQL_USER`, `APK_SQL_PASSWORD`, `APK_MQTT_USERNAME`, `APK_MQTT_PASSWORD`, `APK_POD=POD.databus`.

The image build takes the secret `apk_deps_token` from `APK_DEPS_TOKEN` (`Docker/docker-compose.yml:117`, `:174-176`).

The mint scripts read `APK_MQTT_OPERATOR_PASSWORD`, `APK_MQTT_MACHINE_PASSWORD`, `APK_MQTT_DOCKTOR_PASSWORD`, `APK_MQTT_DOCKER_ENGINE_PASSWORD`, `APK_MQTT_BAREMETAL_LAUNCHER_PASSWORD`, `APK_MQTT_ESP32_PASSWORD` (`SRC/mint_operator_credentials.sh:58-65`; an unset one is generated and shown once) and `APK_BROKER_IMAGE` (default `eclipse-mosquitto:2.0.22`).

## Public bridge (opt-in, `SRC/mosquitto_public_bridge.conf`)

To `broker.emqx.io:8883` over TLS, MQTT 3.1.1, outbound only:

| Connection | Topics under `APK.audio/` | QoS | Retain |
|---|---|---|---|
| `apkaudio-public-out` | `System/Agents/#`, `System/Missions/#`, `System/ContainerManager/#` | 0 | no |
| `apkaudio-public-panels` | `System/Gui/Panels/#` | 0 | yes |
| `apkaudio-public-panels` | `Discovery/_engine/setup/#` | 1 | yes |

## Scripts

`SRC/check.sh [--static]`, `SRC/mint_broker_credentials.sh [dir]`, `SRC/mint_operator_credentials.sh [dir]`, `SRC/test_operator_acl.sh [port]` (default 18830, never 1883).

The bridge uses `cleansession true`, `try_private false`, `notifications false`, `restart_timeout 30` (`SRC/mosquitto_public_bridge.conf:144-212`). The overlay `Docker/public-bridge.broker-mosquitto.yml` mounts `mosquitto_public_bridge_entry.conf` (`include_dir /mosquitto/config/conf.d`), then the bench file and the bridge file.

## Compose overlays

| File | Contract |
|---|---|
| `Docker/docker-compose.operator.yml` | mounts `mosquitto_local_operator.conf` and the `SRC/operator/` folder; that file is the live file plus `password_file` and `acl_file`, anonymous still allowed |
| `Docker/docker-compose.portal-broker.yml` | project `apk-audio`; includes `WEB.Traffic-Router`, `WEB.Frontend-Assets`, `WEB.OsApi`, `CLOCK.Heartbeat`, `CAPTURE.Recorder`, `DATABASE.server.BIM` and this stack (`:47-54`) |
| `Docker/docker-compose.portal-broker.host.yml` | host networking, no published ports, `mosquitto.conf` and `SRC/broker` mounted (authenticated variant) (`:27-76`) |

## Script behaviour

- Credential files must be owner `1883:1883`, mode `0600`; `own_by_broker` returns 3 if not (`SRC/own_by_broker.sh:17-40`).
- `mint_broker_credentials.sh` refuses (exit 1) when `passwd` exists. It mints eight users (`:23-46`). `mint_operator_credentials.sh` keeps `passwd`, adds missing identities and refreshes the `acl` (`:67-95`).
- `check.sh` exits non-zero on any failure; it checks compose files, shell syntax, config drift and the image pin. `test_operator_acl.sh` compares `acl.local` with `contracts/python` `apkaudio_contracts.machine_command.acl_deny_patterns()` (`:85-87`).

## Audit coverage

Line-by-line audit, 2026-12-24.

Files read: `Docker/*`, every file in `SRC/` that is tracked, `.gitignore`. These were read with comment and blank lines filtered out, so comment text was not audited.

First-party files not read: `README.md`. The untracked credential folders `SRC/broker/` and `SRC/operator/` were not opened.
