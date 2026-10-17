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
# is its own stack repo, PODS/POD.THICK/PLUGINS/PLUGIN.SQL (source in SRC/), a
# member of the plugin workspace (PODS/POD.THICK/DISCOVERY.Engine/SRC). Hosting is a
# COMPOSE fact, not a directory fact: this image builds the binary out of that
# stack and runs it here.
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
# is a member of APK:discovery/SRC/Cargo.toml, and cargo resolves all of a
# workspace's members before it compiles one, so a tree with only
# APK:plugin:SQL/SRC in it does not build. `-p apkaudio-sql` below is what keeps
# the COMPILE down to one crate. Each member is its own stack repo at the pod
# root, one COPY per SRC/ (a directory source copies its CONTENTS). The list is
# APK:discovery/Docker/Dockerfile's; keep the two in step.
# The destination MIRRORS the source, which makes the depth correct rather than
# lucky: every member reaches contracts as `…/APK:BareMetal/SRC/contracts/rust`.
# In a checkout that is a SYMLINK to <repo>/contracts, which COPY would carry as
# a link pointing out of the image, so the two directories the crate needs are
# copied as REAL paths to the place the link names. contracts/tokens rides along
# and must: the contracts crate compiles the brand token in with include_str!.
# JSON-array form because the tree contains directories with spaces. The cost is
# bounded by the context-root .dockerignore.
COPY ["contracts/rust",   "./PODS/POD.THICK/NODE.BareMetal/SRC/contracts/rust"]
COPY ["contracts/tokens", "./PODS/POD.THICK/NODE.BareMetal/SRC/contracts/tokens"]
COPY ["PODS/POD.THICK/LIBRARY/LIB.MAC_LOOKUP/SRC",    "./PODS/POD.THICK/LIBRARY/LIB.MAC_LOOKUP/SRC"]
COPY ["PODS/POD.THICK/LIBRARY/LIB.EMBER/SRC",         "./PODS/POD.THICK/LIBRARY/LIB.EMBER/SRC"]
COPY ["PODS/POD.THICK/LIBRARY/LIB.MQTT/SRC",          "./PODS/POD.THICK/LIBRARY/LIB.MQTT/SRC"]
COPY ["PODS/POD.THICK/LIBRARY/LIB.NCP/SRC",           "./PODS/POD.THICK/LIBRARY/LIB.NCP/SRC"]
COPY ["PODS/POD.THICK/LIBRARY/LIB.SMPTE2138/SRC",     "./PODS/POD.THICK/LIBRARY/LIB.SMPTE2138/SRC"]
COPY ["PODS/POD.THICK/LIBRARY/LIB.SNMP/SRC",          "./PODS/POD.THICK/LIBRARY/LIB.SNMP/SRC"]
COPY ["PODS/POD.THICK/LIBRARY/LIB.BENCH/SRC",         "./PODS/POD.THICK/LIBRARY/LIB.BENCH/SRC"]
COPY ["PODS/POD.THICK/INSTRUMENTS",                     "./PODS/POD.THICK/INSTRUMENTS"]
COPY ["PODS/POD.THICK/DATA/DATA.ESP32/SRC",        "./PODS/POD.THICK/DATA/DATA.ESP32/SRC"]
COPY ["PODS/POD.THICK/DATA/DATA.NETWORK/SRC",      "./PODS/POD.THICK/DATA/DATA.NETWORK/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.AES67/SRC",      "./PODS/POD.THICK/PLUGINS/PLUGIN.AES67/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.AES70/SRC",      "./PODS/POD.THICK/PLUGINS/PLUGIN.AES70/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.DANTE/SRC",      "./PODS/POD.THICK/PLUGINS/PLUGIN.DANTE/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.MILAN/SRC",      "./PODS/POD.THICK/PLUGINS/PLUGIN.MILAN/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.PING/SRC",       "./PODS/POD.THICK/PLUGINS/PLUGIN.PING/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SOUNDCARD_IN/SRC",  "./PODS/POD.THICK/PLUGINS/PLUGIN.SOUNDCARD_IN/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SOUNDCARD_OUT/SRC", "./PODS/POD.THICK/PLUGINS/PLUGIN.SOUNDCARD_OUT/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.PTP/SRC",        "./PODS/POD.THICK/PLUGINS/PLUGIN.PTP/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.DNSSD/SRC",      "./PODS/POD.THICK/PLUGINS/PLUGIN.DNSSD/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.PRINTERS/SRC",   "./PODS/POD.THICK/PLUGINS/PLUGIN.PRINTERS/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.RAVENNA/SRC",    "./PODS/POD.THICK/PLUGINS/PLUGIN.RAVENNA/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SAP/SRC",        "./PODS/POD.THICK/PLUGINS/PLUGIN.SAP/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.APPLETV/SRC",    "./PODS/POD.THICK/PLUGINS/PLUGIN.APPLETV/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.CHROMECAST/SRC", "./PODS/POD.THICK/PLUGINS/PLUGIN.CHROMECAST/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.PLAYSTATION/SRC", "./PODS/POD.THICK/PLUGINS/PLUGIN.PLAYSTATION/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.NETBOX/SRC",     "./PODS/POD.THICK/PLUGINS/PLUGIN.NETBOX/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.NETGEAR/SRC",    "./PODS/POD.THICK/PLUGINS/PLUGIN.NETGEAR/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.TRENDNET/SRC",   "./PODS/POD.THICK/PLUGINS/PLUGIN.TRENDNET/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.DESKTOP_MONITOR/SRC", "./PODS/POD.THICK/PLUGINS/PLUGIN.DESKTOP_MONITOR/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SERIAL_COM/SRC", "./PODS/POD.THICK/PLUGINS/PLUGIN.SERIAL_COM/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SPACENAVIGATOR/SRC", "./PODS/POD.THICK/PLUGINS/PLUGIN.SPACENAVIGATOR/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.MIDI/SRC",       "./PODS/POD.THICK/PLUGINS/PLUGIN.MIDI/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.NMOS/SRC",       "./PODS/POD.THICK/PLUGINS/PLUGIN.NMOS/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.NMOS_CONTROL/SRC", "./PODS/POD.THICK/PLUGINS/PLUGIN.NMOS_CONTROL/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.OSC/SRC",        "./PODS/POD.THICK/PLUGINS/PLUGIN.OSC/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC",        "./PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC"]
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.VISA/SRC",       "./PODS/POD.THICK/PLUGINS/PLUGIN.VISA/SRC"]
# Last, because it is the one that names all the others: the workspace
# manifest, the lockfile and RUNNER (apk-plugin-runner).
COPY ["PODS/POD.THICK/DISCOVERY.Engine/SRC",     "./PODS/POD.THICK/DISCOVERY.Engine/SRC"]
COPY ["PODS/POD.database/DATABASE.server.SQL", "./DOCKERS/DATABASE.server.SQL"]

RUN cargo build --release \
      --manifest-path "PODS/POD.THICK/DISCOVERY.Engine/SRC/Cargo.toml" \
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
COPY ["PODS/POD.THICK/PLUGINS/PLUGIN.SQL/SRC/config.ini", "/app/config.ini"]

# NO CREDENTIALS ARE BAKED IN: the six APK_SQL_* and two APK_MQTT_* names arrive
# from the environment at run time, never from config.ini, which the
# orchestrator publishes RETAINED to the bus.
ENTRYPOINT ["sql-capture"]
