# Contracts: DATABUS.Broker.MQTT

The broker is transport. It owns no topic tree of its own. It gives the wire, the retained store and the access rules that every other contract uses.

## Wire

| Contract | Value | Kept at |
|---|---|---|
| MQTT 3.1.1 | `127.0.0.1:1883` | `Docker/docker-compose.yml` `ports:` |
| MQTT over WebSockets | `127.0.0.1:9001` | the same |
| Names on the compose network | `mqtt`, `broker`, `mosquitto`, `Storage-Broker`, `Portal-Broker` | `Docker/docker-compose.yml:74-81` |
| Authentication (live) | anonymous | `SRC/mosquitto_local.conf` |
| Retained and queued messages | persisted in `/mosquitto/data/`, volume `apk-audio-mqtt_broker-data`; queues unlimited | `SRC/mosquitto_local.conf`; compose volumes |
| Health | a `$SYS/#` message within 3 s | compose `healthcheck` |
| Protected container | label `apk.audio.protected=true`, `restart: always` | `Docker/docker-compose.yml:52-55` |
| Self-description | `audio.apk.purpose`, `audio.apk.endpoint.1..2` | compose labels |

## Access rules (operator overlay, `SRC/acl.local`)

Anonymous clients read and write everything, except these:

- write to `APK.audio/System/BareMetal/.../outgoing/command` (1 to 4 levels);
- any topic under `APK.audio/System/ContainerManager/docker/`.

| User | May |
|---|---|
| `apkaudio-operator` | everything except the Docker bus; the only writer of machine commands |
| `apkaudio-machine` | read machine commands |
| `apkaudio-docktor` | read `docker/request`, write `docker/reply/#` |
| `apkaudio-docker-engine`, `apkaudio-baremetal-launcher` | write `docker/request`, read `docker/reply/#` |
| `apkaudio-esp32` | write `APK.audio/System/BareMetal/ESP32/<client id>/#` only |

`SRC/acl.example` with `SRC/mosquitto.conf` is the authenticated version (`allow_anonymous false`), with users `apkaudio-agent`, `-ui`, `-operator`, `-machine` and the service users.

## `Broker-SqlCapture` (configuration owned by PLUGIN.SQL)

| Direction | Topic | Retain |
|---|---|---|
| subscribe | `APK.audio/#` (`topic_listen`) | |
| ignore | `APK.audio/System/Protocols/sql/#`, `APK.audio/Gui/Sql/#`, `$SYS/#`, `APK.audio/+/monitor/in`, `APK.audio/System/Gui/Discovered/#`, `APK.audio/System/Census/#` | |
| publish | `APK.audio/Gui/Sql/Status/{field}`, `APK.audio/Gui/Sql/Capture/{field}` | yes |
| publish | `APK.audio/System/Protocols/sql/pub` | yes |

The source of these keys is `PLUGIN.SQL/SRC/config.ini`. The rows follow the delta-capture schema of `NODE.BareMetal`, through `sql-proxy:3306`.

## Environment (`sql-capture`)

`BROKER_HOST` (`mqtt`), `BROKER_PORT` (1883), `BUS_LABEL` (`local`), `APK_SQL_HOST` (`sql-proxy`), `APK_SQL_PORT`, `APK_SQL_DATABASE`, `APK_SQL_USER`, `APK_SQL_PASSWORD`, `APK_MQTT_USERNAME`, `APK_MQTT_PASSWORD`, `APK_POD=POD.databus`.

The mint scripts read `APK_MQTT_OPERATOR_PASSWORD`, `APK_MQTT_MACHINE_PASSWORD` and `APK_BROKER_IMAGE` (default `eclipse-mosquitto:2.0.22`).

## Public bridge (opt-in, `SRC/mosquitto_public_bridge.conf`)

To `broker.emqx.io:8883` over TLS, MQTT 3.1.1, outbound only:

| Connection | Topics under `APK.audio/` | QoS | Retain |
|---|---|---|---|
| `apkaudio-public-out` | `System/Agents/#`, `System/Missions/#`, `System/ContainerManager/#` | 0 | no |
| `apkaudio-public-panels` | `System/Gui/Panels/#` | 0 | yes |
| `apkaudio-public-panels` | `Discovery/_engine/setup/#` | 1 | yes |

## Scripts

`SRC/check.sh [--static]`, `SRC/mint_broker_credentials.sh [dir]`, `SRC/mint_operator_credentials.sh [dir]`, `SRC/test_operator_acl.sh [port]` (default 18830, never 1883).
