# Principles — DATABUS.Broker.MQTT

What this stack keeps, and where. Ecosystem rules are cited, not copied: the root
[Dockers doctrine](../../../../../Documentation/🏛Philosophy/Dockers/readme.Dockers.md) (law numbers below are its).

| Principle | Kept by |
|---|---|
| **One bus.** A single broker; the decommissioned names survive as aliases so `Storage-Broker:1883`, `mqtt` and `broker` still resolve. | `networks.default.aliases`, `Docker/docker-compose.yml:74-81`; `docker-compose.portal-broker.yml` `include:`s this file instead of starting its own |
| **The bus is protected infrastructure.** Brought back after any crash or daemon restart; DockTor never stops or removes it. | `restart: always` and `apk.audio.protected: "true"` at `Docker/docker-compose.yml:52-55`; `is_protected_container` / `ensure_broker` in `MANAGER.Docktor/K8/_common.sh` |
| **Anonymous and loopback are a pair.** `mosquitto_local.conf` allows anonymous on `0.0.0.0` inside the container, so both published ports are `127.0.0.1`. Widening means `mosquitto.conf` + `acl.example` together. | `ports:` at `Docker/docker-compose.yml:70-72`; header SECURITY note; `SRC/mosquitto.conf` |
| **Host networking takes the authenticated config.** With no port mapping left to confine it, the broker runs `allow_anonymous false` + `password_file` + `acl_file`. | `Docker/docker-compose.portal-broker.host.yml` (`mosquitto.volumes`) |
| **Local by default; the public bridge is opt-in and outbound-only.** Status families cross unretained; device panels and discovery setups cross retained (owner, 2026-10-31); nothing comes inbound. | `topic … out` lines in `SRC/mosquitto_public_bridge.conf`; `Docker/public-bridge.broker-mosquitto.yml` |
| **Record changes, not samples.** The capture writes a row only when a value moved, and ignores its own and noisy families. | `PLUGIN.SQL/SRC` DeltaEngine; `topic_ignore` at `PLUGIN.SQL/SRC/config.ini:77` |
| **Secrets never ride the bus.** `APK_SQL_*` come from the environment, because `apk-plugin-runner` publishes `config.ini` retained. | `sql-capture.environment`, `Docker/docker-compose.yml:150-161` |
| **Pass the config, never default it.** A missing config would exit 0 having done nothing. | `--config /app/config.ini` in `sql-capture.command`, `Docker/docker-compose.yml:134` |
| **The database is not in this stack.** One timeline, one owner: the capture writes through `sql-proxy`. | `APK_SQL_HOST` default at `Docker/docker-compose.yml:151`; compose footer |
| **Host, do not build, another repo's code.** The capture's recipe is PLUGIN.SQL's own; this compose points at it and pins nothing of its own. | `sql-capture.build` in `Docker/docker-compose.yml` → `PLUGIN.SQL/Docker/Dockerfile` |
| **State in a volume pinned by name** (law 7). | `apk-audio-mqtt_broker-data` at `Docker/docker-compose.yml:180` |
| **Who may drive the Docker socket is decided at the broker.** MQTT 3.1.1 does not tell a subscriber who published, so DockTor cannot check its requester; under the operator ACL only `apkaudio-docker-engine` and `apkaudio-baremetal-launcher` may publish `ContainerManager/docker/request` and only `apkaudio-docktor` may hear it or write `…/reply/#` (anonymous, the operator and every other identity are denied both). | `SRC/acl.local`, `SRC/acl.example`; tests 10–15 in `SRC/test_operator_acl.sh` |
| **One file per live broker config, no shared include** (2026-10-30 audit, kept by design). The live variants (`mosquitto_local`, `_local_operator`, `mosquitto.conf`) are each a whole config baked or bound as ONE file into the protected broker (law 8), so a broker never starts with half its config because a shared `conf.d/` was not copied or mounted beside it; the opt-in public bridge is the one entry that includes, and its overlay binds all three of its parts. The duplication that costs is held by a test instead: `SRC/check.sh` fails when `mosquitto_local_operator.conf` stops being `mosquitto_local.conf` plus its two security lines, or a variant's persistence/queue block differs. | `SRC/check.sh` lane 3 |
| **A pinned base.** `eclipse-mosquitto:2.0.22`, the same tag in the image and every script that runs mosquitto tools. | `Docker/Dockerfile.broker`; `SRC/check.sh` lane 4 |
| **A tester that runs where it lives.** `mqtt_tester.py` needs nothing outside this repository. | `Documentation/🤝Standards and Protocols/Protocols/mqtt/mqtt_tester.py` |

## Where the code bends a rule

- **The broker's config is baked** (law 8, owner decision 2026-10-30): `Docker/Dockerfile.broker` copies
  `SRC/mosquitto_local.conf` into `broker-mosquitto:local`, which the compose file builds and DockTor's `ensure_broker`
  builds when it is missing. Editing the `.conf` now means a rebuild (`up -d --no-deps --build mosquitto`), not a restart.
- **The bridge overlay is three bind mounts** (entry, bench config, bridge) for the same reason as the first point.
