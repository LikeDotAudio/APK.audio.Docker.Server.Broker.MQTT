# Delivery — DATABUS.Broker.MQTT

| | |
|---|---|
| **Built by** | `Broker-Mosquitto`: `Docker/Dockerfile.broker` — `eclipse-mosquitto:2.0.22` (pinned) with `SRC/mosquitto_local.conf` baked in, image `broker-mosquitto:local`. `Broker-SqlCapture`: `docker compose … build` with PLUGIN.SQL's `Docker/Dockerfile` and `PLUGIN.SQL/SRC` as the context (`context: ../../../POD.THICK/PLUGINS/PLUGIN.SQL/SRC`), image `broker-sqlcapture:local`, Rust 1.94 build stage, `cargo build --release --locked --bin sql-capture`. |
| **Bakes from other repos** | Nothing. `Broker-SqlCapture` is built by PLUGIN.SQL's own `Docker/Dockerfile` (context `PLUGIN.SQL/SRC`, `--locked` against `sdk-v0.7`); a PLUGIN.SQL edit needs a rebuild of that image. |
| **Tested by** | `SRC/check.sh` — compose config for every file in `Docker/`, bash -n, config-variant drift, pinned tag, and `SRC/test_operator_acl.sh` (throwaway broker); the broker's healthcheck; `mqtt_tester.py` against the live bus. The capture's Rust tests live in PLUGIN.SQL. Smoke: [SMOKE.md](../🧩Manual%20and%20Artifacts/SMOKE.md). |
| **Started by** | DockTor (`ensure_broker`: `up -d --no-deps --no-build mosquitto`, then the stack-mates), `WEB.Frontend-Assets/SRC/launcher/launch.py` (portal-broker file, plus the host overlay on host networking), or compose by hand. |
| **Lands at** | `127.0.0.1:1883`, `127.0.0.1:9001` on the bench host; `/mqtt` through the gateway at `https://apk.local/mqtt`; rows in `bus_delta` in the SQL cluster. Volume `apk-audio-mqtt_broker-data`. |
| **Source** | https://github.com/LikeDotAudio/APK.audio.Docker.Server.Broker.MQTT.git, a submodule of APK.audio at `PODS/POD.databus/`; pushed by the root's `.apk.scripts/deploy_all.py`. |

## Not automated

- No CI (the root CI verifies nothing by design; `SRC/check.sh` is run by hand) and no registry; images are local.
- Broker credentials for the authenticated config are minted per bench by `SRC/mint_broker_credentials.sh` into `SRC/broker/` (gitignored); the host overlay binds that folder at `/broker` and refuses to start without it.
- The public bridge is opt-in by adding the overlay by hand.
- A config edit reaches the running broker only by a restart, which DockTor will not do to a protected container on its own.

## Delivered 2026-11-04 – 2026-11-05

From this repository's own commits (the commit message is the record):

- feat(portal): include DATABASE.server.BIM so the gateway reaches bim:8150 (`668670b`)
- portal broker includes CAPTURE.Recorder — the data recorder agent (ROAD-3532) (`913d4f6`)

## Delivered 2026-10-31: portable file names (no `:` `|` or case twins)

- The monorepo now checks out on Windows and macOS: no tracked name holds `<>:"|?*`, a trailing dot or space, a device name or a case-only twin. Colon folders became dot folders (the POD.x convention).
- References to the renamed folders updated (`DATABASE.schema.SQL`). Docs/comments only, no behaviour change.

## Delivered from the 2026-10-30 audit

- **Docker bus authorization at the broker (for MANAGER.Docktor #2)** — `SRC/acl.local` (the operator ACL)
  now denies anonymous clients and `apkaudio-operator` all access to
  `APK.audio/System/ContainerManager/docker/#`, and adds two identities: `apkaudio-docker-engine` (may publish
  `…/docker/request`, read `…/docker/reply/#`) and `apkaudio-docktor` (the reverse). `SRC/acl.example` (the
  fully authenticated bench) denies the same leaf to agent/ui/operator and carries the same two users;
  `SRC/mint_operator_credentials.sh` mints all four operator-ACL identities (`APK_MQTT_DOCKTOR_PASSWORD`,
  `APK_MQTT_DOCKER_ENGINE_PASSWORD`) and, on a bench that already minted, ADDS missing identities without
  touching the others; `SRC/mint_broker_credentials.sh` mints six. Verified: `SRC/test_operator_acl.sh` 16/16 on
  a throwaway 2.0.22 broker (new checks 10–14: anonymous request dropped, engine→docktor delivered,
  docktor→engine delivered, anonymous `#` hears neither, forged anonymous reply dropped, operator refused), and
  the add-missing-identity path on a scratch directory. **Not applied to the live broker**: it takes effect when
  the owner mints (`SRC/mint_operator_credentials.sh`) and restarts Broker-Mosquitto with the operator overlay —
  and only after DockTor and the discovery engine are rebuilt carrying their credentials (both sides are now in
  the code: DockTor `APK_DOCKTOR_MQTT_*`, the engine `APK_DOCKER_BUS_MQTT_*` in `launcher/docker/bus.rs`), or the
  engine loses Docker.
- **Self-described broker endpoints (for MANAGER.Docktor #4)** — `Broker-Mosquitto` carries
  `audio.apk.purpose` and `audio.apk.endpoint.1/2` labels, so DockTor's endpoints.sh reads its two rows from the
  container instead of its hand table (live once the broker is next recreated). `docker compose config -q` passes.
- **One check command** — `SRC/check.sh` runs compose config for every file (overlays layered as used), bash -n,
  the config-variant drift check, the pinned-tag check and `SRC/test_operator_acl.sh`; `--static` skips the
  throwaway broker. Measured 2026-10-30: 0 failed. (No new CI gating: the root CI verifies nothing by design.)
- **Config duplication** — Kept by design: each live variant stays one whole file baked/bound into the protected
  broker (law 8; PRINCIPLES.md "One file per live broker config"); the duplication is held by `SRC/check.sh` lane 3
  instead (operator variant = local + exactly its two security lines; every variant persists and queues alike).
  `SRC/mosquitto_container.conf` is marked retired (nothing binds or bakes it); its deletion waits on
  WEB.Frontend-Assets dropping it from `launch.py` REQUIRED (handoff filed).
- **Broker base image pinned** — `Docker/Dockerfile.broker` is `FROM eclipse-mosquitto:2.0.22` (what `2.0`
  resolved to), and the mint/test/own scripts default to the same tag; `SRC/check.sh` lane 4 holds them together.
  Verified: `docker build -f Docker/Dockerfile.broker SRC` → `mosquitto version 2.0.22`, two listeners baked.
  Tagging releases of this repo is publishing — Needs owner.
- **public-retained-inventory.json removed** — it had no reader in this tree; recoverable from git at
  `f361740:SRC/public-retained-inventory.json`.

### For NODE.BareMetal BM-11 (2026-10-30): the instrument launcher's identity

- **`apkaudio-baremetal-launcher`** — `SRC/acl.local` and `SRC/acl.example` let it publish
  `ContainerManager/docker/request` and read `…/docker/reply/#` (its segment is `baremetal-launcher-<host>-<pid>`,
  and an ACL `topic` cannot match a prefix inside one level, so it reads the reply tree like the engine; what it
  may ASK is DockTor's allow-list). `apkaudio-docktor` already writes `reply/#`. Minted by
  `SRC/mint_operator_credentials.sh` (`APK_MQTT_BAREMETAL_LAUNCHER_PASSWORD`; added to an already-minted bench
  without touching the others) and `SRC/mint_broker_credentials.sh`. NODE.BareMetal reads it from
  `APK_LAUNCHER_MQTT_USERNAME`/`_PASSWORD`. Verified: `SRC/test_operator_acl.sh` 19/19 (new 15a–c: launcher
  request reaches DockTor, DockTor's reply reaches the launcher, a forged anonymous reply does not).
  **Not applied to the live broker**: same mint + restart with the operator overlay as the other docker-bus
  identities.

### Final round (2026-10-30)

- **PLUGIN.SQL owns the sql-capture image (Broker #1)** — `sql-capture.build` now names
  `../../../POD.THICK/PLUGINS/PLUGIN.SQL/SRC` + `../Docker/Dockerfile` (PLUGIN.SQL's recipe); this repo's
  `Docker/Dockerfile`, which copied contracts, the runner and PLUGIN.SQL from the monorepo root, is deleted.
  Verified: `docker compose config` resolves the new context; `docker build -f PLUGIN.SQL/Docker/Dockerfile
  PLUGIN.SQL/SRC` succeeds (binary and `/app/config.ini` present). Hosted container, unchanged name/command/env.
- **SDK pin honoured (Broker #2)** — that recipe builds `--locked` against the SDK tags its git-sourced
  Cargo.lock records (`sdk-v0.5` then, `sdk-v0.7` since PLUGIN.SQL's re-pin); nothing here patches them back to paths any more.
- **Retired config deleted (Broker #4 remainder)** — `SRC/mosquitto_container.conf` is gone now that
  WEB.Frontend-Assets' `launch.py` no longer requires it (1fa0fe5e); recoverable at `155ae19`.

### Go-live of the operator ACL (2026-10-30, owner-approved, run by the coordinator)

- **Live on Broker-Mosquitto** — minted `SRC/operator/{passwd,acl}` (1883, 0600; passwords in the owner's
  `~/.apk.secrets.env`, never in git) and recreated the broker with `docker-compose.operator.yml`
  (`password_file`/`acl_file` active, healthy). Verified: an anonymous subscriber on
  `ContainerManager/docker/#` receives nothing; an `apkaudio-docker-engine` request round trip to DockTor
  answers 200; DockTor, the engine, Node-BareMetal, Portal-OsApi and Plugin-MACHINE reconnected with their
  identities. Its endpoint labels are live, so DockTor's hand rows for it were removed. The "not applied to the
  live broker" notes above are now history. Rollback, if ever needed: `up -d --no-deps --no-build mosquitto`
  with the plain `docker-compose.yml` (baked anonymous config) — DockTor's `ensure_broker` adds the overlay by
  itself while `SRC/operator/` holds both files.

### Build secret for the capture (2026-10-30)

- `sql-capture.build` declares `secrets: [apk_deps_token]`, and the file declares the top-level secret
  `apk_deps_token` from the builder's `APK_DEPS_TOKEN` (PLUGIN.SQL's Dockerfile mounts it as a BuildKit secret to
  fetch the private LIB.MQTT; it never reaches a layer or git). `docker compose config -q` and `SRC/check.sh` pass.
  **Needs owner:** `APK_DEPS_TOKEN` is empty in `~/.apk.secrets.env`, so a rebuild of `broker-sqlcapture:local`
  waits on the owner setting it (the running Broker-SqlCapture is unaffected).

### ESP32 board identity (2026-10-31)

- **`apkaudio-esp32`** — `SRC/acl.local` and `SRC/acl.example` add the user with
  `pattern write APK.audio/System/BareMetal/ESP32/%c/#` (the board's MQTT client id is its node id), and no other
  grant. Mosquitto applies `pattern` lines to every client; for anonymous that adds nothing (it already writes
  `#`), for the other identities only a write under `ESP32/<their own client id>/`. Minted by
  `SRC/mint_operator_credentials.sh` (`APK_MQTT_ESP32_PASSWORD`, added to an already-minted bench) and
  `SRC/mint_broker_credentials.sh`. Verified: `SRC/test_operator_acl.sh` 23/23 (new 16a–d: own subtree delivered,
  another board's id / outside the subtree / the docker bus refused). Live after the owner re-mints and restarts.

## Releases
- **Released `2.0.0`, tag `v2.0.0`** (2026-11-01, ROAD-3452, the owner's V2) — no SDK pin; every manifest says 2.0.0; GitHub release `v2.0.0`.
