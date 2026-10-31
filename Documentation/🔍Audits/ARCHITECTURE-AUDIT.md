# 🔍 Architecture audit — DATABUS.Broker.MQTT (2026-10-30)

Audited against the APK.audio multi-repo architecture standard: coupling, boundaries, duplication, contracts.
← [Audits](INDEX.md) · Improvements: [🛣Roadmap/IMPROVEMENTS.md](../%F0%9F%9B%A3Roadmap/IMPROVEMENTS.md)

## Bounded context
The house MQTT broker (`Broker-Mosquitto`, eclipse-mosquitto 2.0 with a baked config) and its configuration family (anonymous, operator-ACL, fully authenticated, public bridge), plus the hosting of `Broker-SqlCapture`, whose code belongs to PLUGIN.SQL. Config files, shell scripts, compose; 36 tracked files. Everything was read.

## Context map
| Talks to | How (topic / endpoint / file / import) | Relationship |
|---|---|---|
| Every agent, plugin, worker, browser shell | MQTT `127.0.0.1:1883`, WS `127.0.0.1:9001`, aliases `mqtt`/`broker`/`mosquitto`/`Storage-Broker`/`Portal-Broker` (`Docker/docker-compose.yml:62-75`) | Supplier of the transport (carries every Published Language, owns none) |
| PLUGIN.SQL | Dockerfile builds its `sql-capture` from `PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC` and copies its `config.ini` (`Docker/Dockerfile:61,89`) | Shared build — cross-repo COPY |
| contracts (repo root), DISCOVERY.Engine RUNNER | COPY + `--config patch` to path (`Docker/Dockerfile:57-65`) | Conformist (by path, not by SDK tag) |
| contracts `machine_command::acl_deny_patterns()` | `SRC/acl.local` mirrors it; `SRC/test_operator_acl.sh` check 9 holds it | Conformist, with a boundary test |
| MANAGER.Docktor ↔ DISCOVERY.Engine docker bus | `SRC/acl.local` grants `ContainerManager/docker/{request,reply/#}` to `apkaudio-docker-engine` / `apkaudio-docktor` only | Supplier of the authorization |
| MANAGER.Docktor | `apk.audio.protected` label + `ensure_broker` in `K8/_common.sh` | Customer (protected infrastructure, house rule) |
| WEB.Traffic-Router, WEB.Frontend-Assets, WEB.OsApi, CLOCK.Heartbeat | `include:` of their compose files (`Docker/docker-compose.portal-broker.yml:47-51`) | Aggregator by relative path |
| DATABASE.server.SQL | capture writes `sql-proxy:3306` (compose `sql-capture.environment`) | Customer–Supplier |
| test.mosquitto.org | opt-in out-only bridge (`SRC/mosquitto_public_bridge.conf`) | Published Language (status families only) |

## Scorecard
| Category | Score (0–3) | Finding |
|---|---|---|
| Coupling & Cohesion | 1 | the broker half is clean; the capture image still builds another repo's crate from the monorepo root (waiting on PLUGIN.SQL), and the portal file includes four other repos' stacks by path (documented aggregator) |
| Boundary Integrity | 3 | the broker owns no topics; the ACL is derived from the contracts' deny list and now also confines the Docker bus to its two identities; secrets stay out of the retained config |
| Duplication Control | 3 | live variants are whole files by design, held together by `check.sh`; the retired container variant awaits deletion |
| Testing & Contracts | 3 | `./check.sh`: compose, bash, drift, pin, and the 16-check ACL boundary test on a throwaway broker |
| Change management | 2 | base image pinned to 2.0.22; decommissioned names kept as aliases; the capture still bypasses its SDK pin (waiting on PLUGIN.SQL); no repo tags (needs owner) |
Score key: 3 meets the standard · 2 minor gaps · 1 significant gaps · 0 absent / violated.

## Findings
1. **The capture is hosted here but built from PLUGIN.SQL.** `Docker/docker-compose.yml` builds with `context: "../../../.."` (monorepo root) and `Docker/Dockerfile` COPYs `contracts/`, `DISCOVERY.Engine/SRC/RUNNER` and `PLUGIN.SQL/SRC`, then copies PLUGIN.SQL's `config.ini`. A PLUGIN.SQL change can break this repo's build with no commit here. Waiting on PLUGIN.SQL (handoff filed).
2. **The SDK is patched back to paths.** `Docker/Dockerfile` rewrites the `sdk-v*` git deps of PLUGIN.SQL into monorepo paths, so the image never builds the SDK version the crate's manifest names. Waiting on PLUGIN.SQL regenerating its lockfile (handoff filed).
3. **Good: the broker image is self-contained.** `Docker/Dockerfile.broker` + context `SRC/` bakes one file; no host bind can go missing. Its base is now pinned (`eclipse-mosquitto:2.0.22`).
4. **Good: ACL follows the contract and is tested.** `SRC/acl.local` denies the four `…/outgoing/command` depths and the Docker bus leaf; `SRC/test_operator_acl.sh` imports `apkaudio_contracts.machine_command.acl_deny_patterns` and fails if they differ, plus 15 behavioural checks on port 18830. It reaches the contracts by `sys.path.insert(… '../../../../contracts/python')` — a path hack, but in a test.
5. **Good: loopback and anonymous are a pair, in fact.** Ports `127.0.0.1:1883/9001`, with the authenticated shape `SRC/mosquitto.conf` + `SRC/acl.example` ready.
6. **Aggregator by path.** `Docker/docker-compose.portal-broker.yml` `include:`s four stacks in two other pods by relative path. This is the documented system start (launch.py) and the house aggregator pattern, so it is noted, not penalised as a defect.
7. **Repo tags.** This repo carries no release tags. Needs owner: tagging is publishing.

Findings on config sprawl, the unread inventory, the floating base tag and the missing check command were delivered — see [🌍Publishing/DELIVERY.md](../%F0%9F%8C%8DPublishing/DELIVERY.md).
