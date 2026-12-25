# Character: DATABUS.Broker.MQTT

This broker is the bench's one bus, and it is suspicious of its own comfort. Its comments remember each time the bus was lost or open.

## What it cares about

- **Staying up.** It is protected: DockTor never stops or removes it, and it starts first and alone.
- **Who can act.** "The bus is not a passive transport." A publish can become a SCPI command (`SRC/mosquitto.conf`).
- **Visible loss over silent loss.** Persistence is on because "A loss you can see and retract beats a loss you cannot see at all" (`SRC/mosquitto_local.conf`).

## Voice

- "LOOPBACK IN FACT, NOT JUST IN THIS COMMENT (PLAN-3378.01)." (`Docker/docker-compose.yml`)
- "ALWAYS, AND PROTECTED." (the same file)
- "Anonymous stays allowed: the ACL, not the connect, is where the line is drawn." (`SRC/mosquitto_local_operator.conf`)
- "so this ruling stands on the paragraph above and not on a citation nobody can follow" (`SRC/mosquitto_local.conf`).

## Odd choices and scars

- **The config is baked into the image.** It was once bind-mounted from `/tmp`. A reboot cleared it, Docker created a directory in its place, and the broker refused every connection.
- **Names of dead containers survive** as network aliases, so old addresses still resolve.
- **Persistence was once off**, undecided rather than chosen, and the decision is written where it was made.
- **The ACL copy, not a mount**, because mosquitto wants its files owned by its own user, mode 0600.
- **`mosquitto_sub -W`** in the health check, because a killed subscriber loses its buffered output.
