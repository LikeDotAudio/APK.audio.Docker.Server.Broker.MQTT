# PODS/POD.databus/DATABUS.Broker.MQTT — the bus stack capture image.
#   docker compose -f 'PODS/POD.databus/DATABUS.Broker.MQTT/Docker/docker-compose.yml' up -d
# ONE binary: `sql-capture`, the DataBus timeline delta capture. It subscribes to
# APK.audio/#, hashes each payload, and writes a row to bus_delta only when a
# topic value actually MOVED. Without `--seconds` it runs under apk-plugin-runner
# (linked in, not a second binary), which publishes its config.ini retained,
# holds the last will and answers `outgoing/selftest_run` for `sql`.
# Everything else about the MQTT stack is mosquitto, an upstream image that
# needs no recipe.
# WHY THE CRATE IS NOT IN THIS FOLDER AND MUST NOT BE MOVED HERE: apkaudio-sql
# is its own stack repo, PLUGIN.SQL under the THICK pod (source in SRC/). Hosting
# is a COMPOSE fact, not a directory fact: this image builds the binary out of
# that stack and runs it here. Since PLAN-3406.01 that crate is ITS OWN cargo
# workspace with its own Cargo.lock, so this image copies only what it links.
# ⚠️ The build context is the REPO ROOT (`context: ../../../..`), so every COPY below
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

# ONLY WHAT sql-capture LINKS, AT THE PATHS IT HAS IN A CHECKOUT (PLAN-3406.01).
# apkaudio-sql is the root of its own workspace, so cargo resolves it alone:
#   contracts      apkaudio-contracts, reached as `…/NODE.BareMetal/SRC/contracts/rust`.
#                  In a checkout that is a SYMLINK to <repo>/contracts, which COPY
#                  would carry as a link pointing out of the image, so the two
#                  directories are copied as REAL paths to where the link points.
#                  tokens/ rides along: apkaudio-contracts include_str!s the brand token.
#   SDK patch      the crate names both from APK.plugin.SDK by tag (it builds from
#                  its own repository); the two `--config patch…` below point them
#                  back at the copied paths, so this build never fetches GitHub
#                  and the --locked lockfile records them as path packages.
#   the runner     apk-plugin-runner, patched to its path. It inherits its edition from the
#                  plugin workspace, so that workspace's ROOT MANIFEST comes too —
#                  cargo reads it for `[workspace.package]` and never loads its
#                  members, so none of the plugins is copied.
#   the crate      PLUGIN.SQL/SRC, with its own Cargo.lock (--locked below).
# A plugin edit no longer reaches this image's build cache; a runner or
# contracts edit still does, because sql-capture links both.
# JSON-array form because the tree contains directories with spaces.
COPY ["contracts/rust",   "./PODS/POD.THICK/NODE.BareMetal/SRC/contracts/rust"]
COPY ["contracts/tokens", "./PODS/POD.THICK/NODE.BareMetal/SRC/contracts/tokens"]
COPY ["PODS/POD.THICK/DISCOVERY.Engine/SRC/Cargo.toml", "./PODS/POD.THICK/DISCOVERY.Engine/SRC/Cargo.toml"]
COPY ["PODS/POD.THICK/DISCOVERY.Engine/SRC/RUNNER",     "./PODS/POD.THICK/DISCOVERY.Engine/SRC/RUNNER"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC",          "./PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC"]

RUN cargo build --release --locked \
      --config 'patch."https://github.com/LikeDotAudio/APK.plugin.SDK".apk-plugin-runner.path="PODS/POD.THICK/DISCOVERY.Engine/SRC/RUNNER"' \
      --config 'patch."https://github.com/LikeDotAudio/APK.plugin.SDK".apkaudio-contracts.path="PODS/POD.THICK/NODE.BareMetal/SRC/contracts/rust"' \
      --manifest-path "PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC/Cargo.toml" \
      --bin sql-capture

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
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC/config.ini", "/app/config.ini"]

# NO CREDENTIALS ARE BAKED IN: the six APK_SQL_* and two APK_MQTT_* names arrive
# from the environment at run time, never from config.ini, which the
# orchestrator publishes RETAINED to the bus.
ENTRYPOINT ["sql-capture"]
