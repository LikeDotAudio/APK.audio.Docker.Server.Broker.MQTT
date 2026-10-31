# 🛣 Improvements — DATABUS.Broker.MQTT (from the 2026-10-30 architecture audit)

What this repo should change to meet the standard, most valuable first. Source: [🔍Audits/ARCHITECTURE-AUDIT.md](../%F0%9F%94%8DAudits/ARCHITECTURE-AUDIT.md).
← [Roadmap](INDEX.md)

| # | Improvement | Category | Effort (S/M/L) | Evidence |
|---|---|---|---|---|
| 1 | Let PLUGIN.SQL own the `sql-capture` Dockerfile and image; this compose references PLUGIN.SQL's Dockerfile (or `broker-sqlcapture:<tag>`) instead of building from the monorepo root. Waiting on PLUGIN.SQL (handoff filed: it provides `Docker/Dockerfile` with context `PLUGIN.SQL/SRC`; this repo then repoints `sql-capture.build` and deletes `Docker/Dockerfile`) | Coupling | M | `Docker/Dockerfile:57-61,89`, `Docker/docker-compose.yml:105-106` |
| 2 | Build `sql-capture` against the SDK tag its lockfile names, not `--config patch` to monorepo paths. Waiting on PLUGIN.SQL (handoff filed: its Cargo.lock still records the SDK crates as path packages, so an unpatched `--locked` build cannot resolve) | Change management | S | `Docker/Dockerfile:64-65` |
| 3 | Delete the retired `SRC/mosquitto_container.conf`. Waiting on WEB.Frontend-Assets (handoff filed: `launch.py` REQUIRED still names it) | Duplication | S | `SRC/mosquitto_container.conf` header |

Delivered items are in [🌍Publishing/DELIVERY.md](../%F0%9F%8C%8DPublishing/DELIVERY.md).
