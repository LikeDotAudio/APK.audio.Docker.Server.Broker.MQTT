# APK:DOCKERS/Server:Broker:MQTT — the bus stack capture image.
#   docker compose -f 'APK:DOCKERS/Server:Broker:MQTT/Docker/docker-compose.yml' up -d
# ONE binary: `sql-capture`, the DataBus timeline delta capture. It subscribes to
# APK.audio/#, hashes each payload, and writes a row to bus_delta only when a
# topic value actually MOVED. Everything else about the MQTT stack is mosquitto,
# an upstream image that needs no recipe.
# WHY THE CRATE IS NOT IN THIS FOLDER AND MUST NOT BE MOVED HERE: apkaudio-sql
# is a member of the ComProtocols workspace and the orchestrator depends on it by
# relative path, and cargo requires a member to live below its workspace root.
# Hosting is a COMPOSE fact, not a directory fact: this image builds the binary
# out of the BareMetal tree and runs it here.
# ⚠️ The build context is the REPO ROOT (`context: ../..`), so every COPY below
#    is repo-root-relative.

# ---------- build ----------
FROM rust:1.94-bookworm AS build

# pkg-config only. Unlike the terminal-node image this builds ONE crate, and
# apkaudio-sql dependency set is pure Rust by construction — `mysql` is pinned
# with default-features off precisely so no C toolchain is needed.
RUN apt-get update && apt-get install -y --no-install-recommends \
        pkg-config \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src

# Not the default <workspace>/target: that lands under a path containing a
# colon, and cargo puts <target-dir>/*/deps on LD_LIBRARY_PATH before running
# anything it built — the colon is that separator, so the build dies with
# "failed to join paths from $LD_LIBRARY_PATH together".
ENV CARGO_TARGET_DIR=/src/target

COPY rust-toolchain.toml ./

# THE NODE TREE WHOLE, TO ONE COLON-FREE ROOT. This used to be three narrow
# COPYs, and all three went stale in one commit when `backend/` dissolved — the
# build died on the first with a path and not a crate, minutes into the stage.
# The destination MIRRORS the source, which makes the depth correct rather than
# lucky: Protocol-sql/Cargo.toml reaches the contracts crate as
# ../contracts/rust, and inside the image that resolves the same way it does in
# a checkout. The sibling recipe in APK:BareMetal/Dockerfile carries the same
# single COPY; keep the two in step.
# WHOLE WORKSPACE, NOT JUST Protocol-sql: the workspace Cargo.toml resolves all
# 24 members, so a tree with one crate in it does not build. `-p apkaudio-sql`
# below is what keeps the COMPILE down to one crate.
# contracts/tokens rides along and must: the contracts crate compiles the brand
# token in with include_str!, and tokens/ is a SIBLING of rust/.
# JSON-array form because the tree contains directories with spaces. The cost is
# bounded by the context-root .dockerignore.
COPY ["APK:PODS/POD:APK/APK:BareMetal/SRC", "./APK:DOCKERS/APK:BareMetal/SRC"]
COPY ["contracts", "./contracts"]
COPY ["APK:PODS/POD:database/DATABASE:server:SQL", "./APK:DOCKERS/DATABASE:server:SQL"]

RUN cargo build --release \
      --manifest-path "APK:DOCKERS/APK:BareMetal/SRC/Cargo.toml" \
      -p apkaudio-sql --bin sql-capture

# ---------- runtime ----------
FROM debian:bookworm-slim AS runtime

# ca-certificates for the MariaDB host when it is not the container beside us;
# mosquitto-clients is the documented debug path from inside this stack, and
# what a person reaches for when the capture reports zero observed.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates mosquitto-clients \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=build /src/target/release/sql-capture /usr/local/bin/

# ⚠️ THE CONFIG IS STAGED AND THEN NAMED ON THE COMMAND LINE: sql-capture
#    defaults --config to env!("CARGO_MANIFEST_DIR")/config.ini, a COMPILE-TIME
#    absolute path inside the build stage that does not exist in this image.
#    Left to the default the binary reads a missing file, `enabled` comes back
#    false, and it exits 0 having captured nothing — a silent no-op that looks
#    exactly like a quiet bus. compose passes --config /app/config.ini.
COPY APK:PODS/POD:APK/APK:BareMetal/SRC/PLUGINS/PLUGIN:protocol:SQL/config.ini /app/config.ini

# NO CREDENTIALS ARE BAKED IN: the six APK_SQL_* and two APK_MQTT_* names arrive
# from the environment at run time, never from config.ini, which the
# orchestrator publishes RETAINED to the bus.
ENTRYPOINT ["sql-capture"]
