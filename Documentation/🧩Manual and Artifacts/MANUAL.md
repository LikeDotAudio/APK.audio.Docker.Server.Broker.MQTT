# Manual: DATABUS.Broker.MQTT

This manual is in Simplified Technical English (ASD-STE100).

## Purpose

This stack runs the one MQTT broker of APK.audio and the recorder beside it. Each agent, plugin, tool and browser shell talks through this broker. The recorder writes each topic change into the SQL database.

## Before you start

- You need Docker with Compose.
- The volume `apk-audio-logs` must exist.
- The recorder needs the SQL proxy of `DATABASE.server.SQL`.

WARNING: A message on the bus can start a command on real laboratory hardware. Keep both ports on 127.0.0.1. To open them wider, use the authenticated configuration.

## Start the broker

1. Go to the APK.audio root folder.
2. Run `docker compose -f 'PODS/POD.databus/DATABUS.Broker.MQTT/Docker/docker-compose.yml' up -d --build`.

To start the web tier with the broker, use `docker-compose.portal-broker.yml` instead.

The broker starts again by itself after a failure or a restart of Docker.

## Connect a client

| Client | Address |
|---|---|
| A program on the same computer | `127.0.0.1:1883` |
| A browser | WebSockets on `127.0.0.1:9001`, or `/mqtt` on the portal |
| A container on the network `apk-audio_default` | host `mqtt` or `broker`, port 1883 |

## Read the bus

1. Run `mosquitto_sub -h 127.0.0.1 -t 'APK.audio/#' -v`.
2. Or run `python3 'Documentation/🤝Standards and Protocols/Protocols/mqtt/mqtt_tester.py' --topic 'APK.audio/#'`.

## Change the configuration

1. Edit `SRC/mosquitto_local.conf`.
2. Make the same change in `SRC/mosquitto_local_operator.conf`.
3. Run `SRC/check.sh --static`.
4. Build the image again with `docker compose ... up -d --no-deps --build mosquitto`.

A restart is not sufficient, because the image holds the file.

![Result of the static checks](../%F0%9F%93%B8Shots/static-checks.png)

*Real output of `SRC/check.sh --static`.*

## Use the operator role

The operator role protects machine commands.

1. Run `SRC/mint_operator_credentials.sh`.
2. Write down the passwords. The script prints them one time only.
3. Give each process its user name and password from the environment.
4. Start the broker with the file `docker-compose.operator.yml` added.
5. Run `SRC/test_operator_acl.sh` to prove the rules on a separate test broker.

CAUTION: Do not put a password in a `config.ini` file. The plugin runner publishes those files on the bus.

## Public bridge

The public bridge is off unless you add `Docker/public-bridge.broker-mosquitto.yml`. It sends some topics out to a public broker.

WARNING: The bridge publishes device panels and discovery setups to a public server. Do not start it when those data are private.

## Troubleshooting

| Problem | Cause | Action |
|---|---|---|
| A client cannot connect from another computer | Both ports are on 127.0.0.1 | Use the gateway `/mqtt`, or use the authenticated configuration |
| The broker exits at start | A password or ACL file is missing | Run the mint script, or remove the overlay |
| Mosquitto warns about file permissions | The owner of the files is wrong | Run the `sudo` lines that the mint script prints |
| Retained data is gone | The volume changed | Keep the volume `apk-audio-mqtt_broker-data` |
| The recorder writes nothing | The SQL proxy is not there | Start `DATABASE.server.SQL` |

## Limits

- The live configuration accepts anonymous clients.
- The broker has no TLS on its local ports.
- The queues have no limit.
- The broker has no screen of its own.
