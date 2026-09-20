# APK:PODS/Server:Broker:MQTT — the bus stack capture image.
#   docker compose -f 'APK:PODS/Server:Broker:MQTT/Docker/docker-compose.yml' up -d
# ONE binary: `sql-capture`, the DataBus timeline delta capture. It subscribes to
# APK.audio/#, hashes each payload, and writes a row to bus_delta only when a
# topic value actually MOVED. Everything else about the MQTT stack is mosquitto,
# an upstream image that needs no recipe.
# WHY THE CRATE IS NOT IN THIS FOLDER AND MUST NOT BE MOVED HERE: apkaudio-sql
# is its own stack repo, APK:PODS/POD:APK_THICK/APK:plugin:SQL (source in SRC/), a
# member of the plugin workspace (APK:plugins:Build/SRC), and the orchestrator
# depends on it by relative path. Hosting is a COMPOSE fact, not a directory
# fact: this image builds the binary out of that stack and runs it here.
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

# THE WHOLE PLUGIN WORKSPACE, AT THE PATHS IT HAS IN A CHECKOUT. apkaudio-sql
# is a member of APK:plugins:Build/SRC/Cargo.toml, and cargo resolves all of a
# workspace's members before it compiles one, so a tree with only
# APK:plugin:SQL/SRC in it does not build. `-p apkaudio-sql` below is what keeps
# the COMPILE down to one crate. Each member is its own stack repo at the pod
# root, one COPY per SRC/ (a directory source copies its CONTENTS). The list is
# APK:plugins:Build/Docker/Dockerfile's; keep the two in step.
# The destination MIRRORS the source, which makes the depth correct rather than
# lucky: every member reaches contracts as `…/APK:BareMetal/SRC/contracts/rust`.
# In a checkout that is a SYMLINK to <repo>/contracts, which COPY would carry as
# a link pointing out of the image, so the two directories the crate needs are
# copied as REAL paths to the place the link names. contracts/tokens rides along
# and must: the contracts crate compiles the brand token in with include_str!.
# JSON-array form because the tree contains directories with spaces. The cost is
# bounded by the context-root .dockerignore.
COPY ["contracts/rust",   "./APK:PODS/POD:APK_THICK/APK:BareMetal/SRC/contracts/rust"]
COPY ["contracts/tokens", "./APK:PODS/POD:APK_THICK/APK:BareMetal/SRC/contracts/tokens"]
COPY ["APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:MAC_LOOKUP/SRC",    "./APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:MAC_LOOKUP/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:EMBER/SRC",         "./APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:EMBER/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:MQTT/SRC",          "./APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:MQTT/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:NCP/SRC",           "./APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:NCP/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:SMPTE2138/SRC",     "./APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:SMPTE2138/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:SNMP/SRC",          "./APK:PODS/POD:APK_THICK/APK:LIBRARY/APK:lib:SNMP/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:DATA/APK:data:INSTRUMENTS/SRC",  "./APK:PODS/POD:APK_THICK/APK:DATA/APK:data:INSTRUMENTS/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:DATA/APK:data:ESP32/SRC",        "./APK:PODS/POD:APK_THICK/APK:DATA/APK:data:ESP32/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:DATA/APK:data:NETWORK/SRC",      "./APK:PODS/POD:APK_THICK/APK:DATA/APK:data:NETWORK/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:AES70/SRC",      "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:AES70/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:DANTE/SRC",      "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:DANTE/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:MILAN/SRC",      "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:MILAN/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SOUNDCARD_IN/SRC",  "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SOUNDCARD_IN/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SOUNDCARD_OUT/SRC", "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SOUNDCARD_OUT/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:PTP/SRC",        "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:PTP/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:DNSSD/SRC",      "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:DNSSD/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:PRINTERS/SRC",   "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:PRINTERS/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:RAVENNA/SRC",    "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:RAVENNA/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SAP/SRC",        "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SAP/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:APPLETV/SRC",    "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:APPLETV/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:CHROMECAST/SRC", "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:CHROMECAST/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:PLAYSTATION/SRC", "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:PLAYSTATION/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:NETBOX/SRC",     "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:NETBOX/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:NETGEAR/SRC",    "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:NETGEAR/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:TRENDNET/SRC",   "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:TRENDNET/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:MIDI/SRC",       "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:MIDI/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:NMOS/SRC",       "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:NMOS/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:NMOS_CONTROL/SRC", "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:NMOS_CONTROL/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:OSC/SRC",        "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:OSC/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SQL/SRC",        "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SQL/SRC"]
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:VISA/SRC",       "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:VISA/SRC"]
# Last, because it is the one that names all the others: the workspace
# manifest, the lockfile and RUNNER (apk-plugin-runner).
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugins:Build/SRC",     "./APK:PODS/POD:APK_THICK/APK:plugin/APK:plugins:Build/SRC"]
COPY ["APK:PODS/POD:database/DATABASE:server:SQL", "./APK:DOCKERS/DATABASE:server:SQL"]

RUN cargo build --release \
      --manifest-path "APK:PODS/POD:APK_THICK/APK:plugin/APK:plugins:Build/SRC/Cargo.toml" \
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
COPY ["APK:PODS/POD:APK_THICK/APK:plugin/APK:plugin:SQL/SRC/config.ini", "/app/config.ini"]

# NO CREDENTIALS ARE BAKED IN: the six APK_SQL_* and two APK_MQTT_* names arrive
# from the environment at run time, never from config.ini, which the
# orchestrator publishes RETAINED to the bus.
ENTRYPOINT ["sql-capture"]
