# Development ideas: DATABUS.Broker.MQTT

Directions that the code and history show. Roadmap items live only in the APK.audio root `roadmap.htm`.

- **Narrow roles instead of full login.** The operator overlay closes only machine commands and the Docker bus, so no existing client breaks (PLAN-3394.01).
- **One identity for each service.** Each process that may act has its own user; the ESP32 role is limited by client id.
- **Remote view through a public broker.** The bridge went to EMQX over TLS, and device panels and setups cross retained (2026-10-31, owner's call).
- **The capture stays a neighbour.** The recorder is built from PLUGIN.SQL's own Dockerfile, so this stack hosts and does not fork it.
- **Retained state has a repair.** A zero-length retained publish removes a stale document.
