# MqttEye

**An MQTT explorer and debugger for your phone.** MqttEye connects to any MQTT broker and shows everything on it the way MQTT Explorer does: a live topic tree, payload inspection, history, charts and diffs, plus a publisher, a watch list and broker statistics. It's built with Flutter for Android and iOS.

<p>
<img src="docs/screenshots/02_topic_tree.png" width="200" alt="Topic tree">
<img src="docs/screenshots/03_topic_value.png" width="200" alt="Topic value">
<img src="docs/screenshots/04_topic_chart.png" width="200" alt="Chart">
<img src="docs/screenshots/05_topic_diff.png" width="200" alt="Diff">
</p>
<p>
<img src="docs/screenshots/06_stream.png" width="200" alt="Live stream">
<img src="docs/screenshots/07_publish.png" width="200" alt="Publish">
<img src="docs/screenshots/08_watch.png" width="200" alt="Watch list">
<img src="docs/screenshots/09_stats.png" width="200" alt="Stats">
</p>

## Features

### Connect to anything
- MQTT **3.1.1** and **5.0**
- **TCP, TLS, WebSocket and secure WebSocket** transports
- Username/password (kept in the iOS Keychain / Android Keystore), a custom client ID with an optional random suffix, and keep-alive, clean-session and session-expiry settings
- **TLS:** a private CA, mutual TLS with a client certificate and key (PEM), or an option to allow self-signed certificates
- **Last Will & Testament**
- **Automatic reconnect** with exponential back-off. It resubscribes after reconnecting and retries right away when the app returns to the foreground.
- **Several brokers connected at the same time**, each with its own workspace
- One-tap public test brokers (HiveMQ, Mosquitto, EMQX). Connections can be imported and exported as JSON.

### Topic tree (MQTT Explorer style)
- A live hierarchical tree with natural sorting, so `sensor2` comes before `sensor10`
- Each row shows the last value inline, a retained badge, and topic and message counts for its subtree
- Rows **flash when their topic updates**
- Filter by any part of the topic path; matching branches expand automatically
- Long-press a row to copy it, publish to it, pin it, expand everything below it, or **delete retained messages**, either for one topic or for a whole subtree
- `$SYS` topics can be shown or hidden

### Topic details
- **Value:** JSON with syntax highlighting, plus Text, **Hex dump** and Base64 views. Also shows metadata (QoS, retain, size, type) and **MQTT 5 properties**: user properties, content type, response topic, correlation data and expiry.
- **History:** every recent message with size, time since the previous message and a changed/unchanged marker. Long-press any two messages to compare them.
- **Chart:** plots numbers, booleans (`true`/`ON` = 1) and **any numeric field inside JSON** (for example `sensor.temperature` or `values[0]`). Shows min, max and average, with a stepped mode.
- **Diff:** a line diff of the last two payloads, or any two you pick, with JSON pretty-printed so changed fields line up
- **Timing:** average, minimum and maximum interval between messages, and the message rate
- Export a topic's history as CSV

### Live stream
- Every message received and published, newest first, colored by topic
- Filter by text or by **MQTT wildcard** (`a/+/c`, `x/#`), optionally searching payloads too. You can also filter by direction and show only retained messages.
- **Pause** freezes the view and counts new messages while it's paused
- Export as **JSON or CSV** through the share sheet

### Publish
- Topic autocomplete from topics you've already seen
- Text, **JSON** (checked before sending, with pretty-print and minify), **Hex** or **Base64** payloads
- QoS 0/1/2 and retain
- MQTT 5 user properties, content type, response topic, correlation data and message expiry
- **Placeholders:** `{{timestamp}}`, `{{iso}}`, `{{counter}}`, `{{random}}`, `{{randomInt}}` and `{{uuid}}`
- **Repeat publishing** at an interval, for simulating devices or light load tests
- A **saved message library** with one-tap send, and a list of recently published messages you can load again

### Watch list
- Pin topics to a dashboard that shows big numbers, JSON fields, sparklines and warnings for stale values

### Stats
- Uptime, ping latency and reconnect count
- Messages and bytes in and out, message rate with a 60-second graph, and the busiest topics
- Broker information read from `$SYS` (version, clients, load)
- A **connection log** of connects, disconnects, errors and subscription acks and rejections

### Subscriptions
- Add, edit, enable, disable and remove subscriptions while connected. Each one shows its broker status (active, pending or rejected) and how many topics it matches.
- MQTT 5 subscription options: *no local*, *retain as published* and *retain handling*

## Getting started

```bash
flutter pub get
flutter run            # on a connected device or emulator
flutter build apk      # Android
flutter build ios      # iOS (needs Xcode)
```

Requires Flutter 3.47 or newer.

## Architecture

```
lib/
  core/        Pure Dart logic: topic tree, wildcard matching, payload codec,
               diff, rolling stats, formatters
  models/      Connection profiles, subscriptions, templates, messages
  services/    MQTT transport (3.1.1 + 5.0), broker session (state machine,
               reconnect, throttled UI updates), profile store, settings, export
  ui/          Screens (connections, session tabs, topic details, editor)
               and widgets (payload view, chart, diff, sparkline)
```

- `MqttTransport` hides the differences between the [`mqtt_client`](https://pub.dev/packages/mqtt_client) and [`mqtt5_client`](https://pub.dev/packages/mqtt5_client) packages behind one interface. It also works around two library issues: `wss://` ignoring a private CA with MQTT 5, and `socketTimeout` shortening the CONNACK wait so much that TLS connections fail.
- `BrokerSession` owns one connection. It handles reconnect with back-off, the topic tree, a bounded message stream, stats and the event log. UI updates are batched to about 8 per second, so busy brokers (thousands of messages per second) don't overwhelm the display.
- Connection details are stored in `shared_preferences`. **Passwords and private keys** are stored in secure storage and never exported.

## Tests

```bash
flutter test --exclude-tags integration,screenshots   # unit + widget tests

# End-to-end tests against a real Mosquitto broker (TCP, TLS, WS, WSS, auth),
# for both MQTT 3.1.1 and 5.0:
eval "$(tool/test_broker/start.sh)"
flutter test test/integration

# Regenerate the screenshots in docs/screenshots:
MQTTEYE_SCREENSHOTS=1 flutter test test/screenshots --update-goldens
```

CI (`.github/workflows/ci.yml`) runs static analysis, the unit, widget and integration tests, an Android release build and an unsigned iOS build.
