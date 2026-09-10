# APK:DOCKERS/Server:Broker:MQTT — the bus stack's capture image.
#
# ONE binary: `sql-capture`, the DataBus timeline delta capture. It subscribes to
# `APK.audio/#`, hashes each payload, and writes a row to `bus_delta` only when a
# topic's value actually MOVED. Everything else about the MQTT stack is
# mosquitto, which is an upstream image and needs no recipe.
#
#   docker compose -f 'APK:DOCKERS/Server:Broker:MQTT/Docker/docker-compose.yml' up -d
#
# WHY THE CRATE IS NOT IN THIS FOLDER, AND MUST NOT BE MOVED HERE. `apkaudio-sql`
# is a member of the ComProtocols workspace, and the orchestrator depends on it
# by relative path (`../../ComProtocols/Protocol-sql`). Cargo requires a member
# to live below its workspace root, so moving the crate beside this Dockerfile
# breaks both. Hosting is therefore a COMPOSE fact, not a directory fact: this
# image builds the binary out of the BareMetal tree and runs it here. The three
# sibling images are built the same way and for the same reason (PLAN-298.01).
#
# NOTE: the build context is the REPO ROOT (`context: ../..`), not this
# directory, so every COPY below is repo-root-relative. Same arrangement, and
# same reason, as APK:DOCKERS/APK:BareMetal/Dockerfile.

# ---------- build ----------
FROM rust:1.94-bookworm AS build

# pkg-config only. Unlike the terminal-node image this builds ONE crate, and
# apkaudio-sql's dependency set is pure Rust by construction -- `mysql` is
# pinned with default-features off precisely so no C toolchain is needed
# (its Cargo.toml says so), and there is no MIDI or protobuf here.
RUN apt-get update && apt-get install -y --no-install-recommends \
        pkg-config \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src

# Not the default `<workspace>/target`: that lands under a path containing a
# colon, and cargo puts <target-dir>/*/deps on LD_LIBRARY_PATH before running
# anything it built -- the colon is that variable's separator, so the build dies
# with "failed to join paths from $LD_LIBRARY_PATH together" before compiling a
# crate. Same reason as .cargo/config.toml at the repo root.
ENV CARGO_TARGET_DIR=/src/target

COPY rust-toolchain.toml ./

# THE NODE TREE WHOLE, TO ONE COLON-FREE ROOT. This used to be three narrow
# COPYs naming `contracts/rust`, `contracts/tokens` and `backend/ComProtocols`.
# On 2026-09-04 `backend/` dissolved and its contents rose to the node root, so
# the protocol workspace IS the node root now and all three sources went stale
# in one commit -- the build died on the first of them with
# `"/APK:DOCKERS/Node:BareMetal/APK:BareMetal": not found`, which names a
# path and not a crate, minutes into the stage.
#
# The destination MIRRORS the source, and that is what makes the depth correct
# rather than lucky: `Protocol-sql/Cargo.toml` reaches the contracts crate as
# `../contracts/rust`, and inside the image that resolves the same way it
# resolves in a checkout. A folder that moves needs no edit here. The sibling
# recipe in APK:BareMetal/Dockerfile carries the same single COPY for the
# same reason; keep the two in step.
#
# WHOLE WORKSPACE, NOT JUST Protocol-sql: the workspace Cargo.toml resolves
# every one of its 24 members, so a tree with one crate in it does not build.
# `-p apkaudio-sql` below is what keeps the COMPILE down to one crate.
#
# `contracts/tokens` rides along, and it must: the contracts crate compiles the
# brand token in with `include_str!` rather than reading it at run time, and
# `tokens/` is a SIBLING of `rust/`, not a file inside it.
#
# JSON-array form because the tree contains directories with spaces
# (`Monitor Probes`). Docker's shell form splits on whitespace and would read
# those as several sources. The cost is bounded by the context-root
# `.dockerignore`, which drops `**/node_modules` and `**/target`.
COPY ["APK:DOCKERS/APK:BareMetal/SRC", "./APK:DOCKERS/APK:BareMetal/SRC"]

RUN cargo build --release \
      --manifest-path "APK:DOCKERS/APK:BareMetal/SRC/Cargo.toml" \
      -p apkaudio-sql --bin sql-capture

# ---------- runtime ----------
FROM debian:bookworm-slim AS runtime

# ca-certificates for the MariaDB host when it is not the container beside us;
# mosquitto-clients is the documented debug path from inside this stack, and is
# what a person reaches for when the capture reports zero observed.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates mosquitto-clients \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=build /src/target/release/sql-capture /usr/local/bin/

# THE CONFIG IS STAGED AND THEN NAMED ON THE COMMAND LINE. `sql-capture`
# defaults `--config` to `env!("CARGO_MANIFEST_DIR")/config.ini`, which is a
# COMPILE-TIME absolute path inside the build stage
# (`/src/APK:DOCKERS/APK:BareMetal/SRC/...`)
# and does not exist in this image. Left to the default the binary reads a
# missing file, `enabled` comes back false, and it exits 0 having captured
# nothing -- a silent no-op that looks exactly like a quiet bus. compose passes
# `--config /app/config.ini`; keep the two in step.
COPY APK:DOCKERS/APK:BareMetal/SRC/Protocol/Protocol-sql/config.ini /app/config.ini

# NO CREDENTIALS ARE BAKED IN. The six APK_SQL_* names and the two APK_MQTT_*
# names arrive from the environment at run time -- never from config.ini, which
# the orchestrator publishes RETAINED to the bus and is therefore readable by
# anything that can subscribe.
ENTRYPOINT ["sql-capture"]
