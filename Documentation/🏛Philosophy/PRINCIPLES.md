# Principles — DATABUS.Broker.MQTT

What this stack keeps, and where. Ecosystem rules are cited, not copied: the root
[Dockers doctrine](../../../../../Documentation/🏛Philosophy/Dockers/readme.Dockers.md) (law numbers below are its).

| Principle | Kept by |
|---|---|
| **One bus.** A single broker; the decommissioned names survive as aliases so `Storage-Broker:1883`, `mqtt` and `broker` still resolve. | `networks.default.aliases`, `Docker/docker-compose.yml:60`; `docker-compose.portal-broker.yml` `include:`s this file instead of starting its own |
| **The bus is protected infrastructure.** Brought back after any crash or daemon restart; DockTor never stops or removes it. | `restart: always` and `apk.audio.protected: "true"` at `Docker/docker-compose.yml:43-45`; `is_protected_container` / `ensure_broker` in `MANAGER.Docktor/K8/_common.sh` |
| **Anonymous and loopback are a pair.** `mosquitto_local.conf` allows anonymous on `0.0.0.0` inside the container, so both published ports are `127.0.0.1`. Widening means `mosquitto.conf` + `acl.example` together. | `ports:` at `Docker/docker-compose.yml:55-57`; header SECURITY note; `SRC/mosquitto.conf` |
| **Host networking takes the authenticated config.** With no port mapping left to confine it, the broker runs `allow_anonymous false` + `password_file` + `acl_file`. | `Docker/docker-compose.portal-broker.host.yml` (`mosquitto.volumes`) |
| **Local by default; the public bridge is opt-in and outbound-only.** Only status families cross, QoS 0, never inbound. | `topic … out 0` lines at `SRC/mosquitto_public_bridge.conf:143-145`; `Docker/public-bridge.broker-mosquitto.yml` |
| **Record changes, not samples.** The capture writes a row only when a value moved, and ignores its own and noisy families. | `PLUGIN.SQL/SRC` DeltaEngine; `topic_ignore` at `PLUGIN.SQL/SRC/config.ini:68` |
| **Secrets never ride the bus.** `APK_SQL_*` come from the environment, because `apk-plugin-runner` publishes `config.ini` retained. | `sql-capture.environment`, `Docker/docker-compose.yml:136-146` |
| **Pass the config, never default it.** A missing config would exit 0 having done nothing. | `--config /app/config.ini` at `Docker/docker-compose.yml:128` |
| **The database is not in this stack.** One timeline, one owner: the capture writes through `sql-proxy`. | `APK_SQL_HOST` default at `Docker/docker-compose.yml:141`; compose footer |
| **The capture image carries only what it links.** | `Docker/Dockerfile` COPY list (contracts, `apk-plugin-runner`, `PLUGIN.SQL/SRC`), PLAN-3406.01 |
| **State in a volume pinned by name** (law 7). | `apk-audio-mqtt_broker-data` at `Docker/docker-compose.yml:165` |
| **A tester that runs where it lives.** `mqtt_tester.py` needs nothing outside this repository. | `Documentation/🤝Standards and Protocols/Protocols/mqtt/mqtt_tester.py` |

## Where the code bends a rule

- **The broker's config is a bind mount, not baked** (law 8). `Docker/Dockerfile.broker` bakes it and builds, but no
  compose file uses it: DockTor's `ensure_broker` raises the broker with `up --no-build`, so a built image would leave a
  fresh bench without a bus. Editing `SRC/mosquitto_local.conf` today needs only a restart.
- **The host overlay binds `SRC/mosquitto.conf` but not the `broker/passwd` and `broker/acl` it names**, so that overlay
  cannot start until credentials reach the container some other way.
- **The bridge overlay is three bind mounts** (entry, bench config, bridge) for the same reason as the first point.
