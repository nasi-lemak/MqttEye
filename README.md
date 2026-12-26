# MqttEye

**An MQTT explorer, debugger and monitor for your phone.** MqttEye shows everything on a broker as a live topic tree, lets you inspect, compare and chart what devices send, and publishes messages while telling you honestly what became of them. Built with Flutter for Android and iOS.

<p>
<img src="docs/screenshots/02_topic_tree.png" width="200" alt="Topic tree">
<img src="docs/screenshots/03_topic_value.png" width="200" alt="Topic value with changes marked">
<img src="docs/screenshots/04_topic_chart.png" width="200" alt="Chart of a JSON field">
<img src="docs/screenshots/05_topic_diff.png" width="200" alt="Diff of two messages">
</p>
<p>
<img src="docs/screenshots/06_stream.png" width="200" alt="Live stream">
<img src="docs/screenshots/07_publish.png" width="200" alt="Publish">
<img src="docs/screenshots/08_dashboard.png" width="200" alt="Dashboard">
<img src="docs/screenshots/09_tools.png" width="200" alt="Tools">
</p>
<p>
<img src="docs/screenshots/14_welcome.png" width="200" alt="First run">
<img src="docs/screenshots/15_editor.png" width="200" alt="Connection editor">
<img src="docs/screenshots/10_sparkplug.png" width="200" alt="Sparkplug B decoded">
<img src="docs/screenshots/16_settings.png" width="200" alt="Settings">
<img src="docs/screenshots/17_export.png" width="200" alt="Sharing messages with sensitive parts hidden">
</p>
<p>
<img src="docs/screenshots/12_tablet_topics.png" width="410" alt="Tablet: topics">
<img src="docs/screenshots/13_tablet_stream.png" width="410" alt="Tablet: stream">
</p>

More: [what changed](CHANGELOG.md) · [before and after](docs/before-after.md) · [privacy](docs/privacy.md) · [measured performance](docs/performance.md) · [checklist for real phones](docs/device-acceptance.md) · [product review and open points](docs/ux-review.md)

## Start without a broker

**Try the demo** opens a simulated home and factory inside the app. It needs no network and no account. Three public test brokers are offered as well, with a warning that anyone can read them; the app never connects to one by itself.

## Features

### Safe on a live system
- **Read-only connections** never publish, from any screen: the rule is enforced below every feature, including auto-responders, sequences, dashboards, replay and the last will.
- **Production brokers** are marked in red everywhere and ask before publishing. You can let single messages through for five minutes, with the time left on screen; replays, device commands and anything automatic always ask.
- **Honest delivery states.** QoS 0 is only ever "sent". QoS 1 and 2 are "waiting", then "acknowledged by the broker", "refused" with its reason (MQTT 5), "no answer" or "unknown" when the connection ended first. An acknowledgement never claims that a device received or did anything. MQTT 3.1.1 brokers can't refuse a message, and the app says so.
- **Everything automatic is visible.** Repeats, sequences, responders and replays show in one bar on every tab, with one button that stops them all.
- The broker's name stands next to the Publish button, and tapping it at the top switches brokers. Drafts, filters, tabs and expanded topics stay as you left them.

### Made for work on site
- **What needs attention:** topics that fell silent, send broken JSON or fail one of your checks are counted below the tree, marked on closed branches and listed with the time it began. A topic only counts as silent if it sent at a steady rate before.
- **When did it change?** The history of a topic shows all messages, only changes, or the changes of one field.
- **One hand is enough:** the Publish button and messages about the connection stand at the bottom and move nothing; one tap after publishing shows what comes back.
- Comfortable or compact rows, stronger contrast for bright light, and a page that explains MQTT's words.

### Phones and tablets
- On tablets, a side rail replaces the bottom bar, with topics and details, or stream and message, side by side. Phones held sideways get the rail too.
- Light and dark theme, and layouts checked at 320 dp width and 200 % text size.

### Connect to anything
- MQTT **3.1.1** and **5.0**
- **TCP, TLS, WebSocket and secure WebSocket** transports
- **Paste a broker URL** such as `mqtts://user@host:8883` and the form fills itself. Only the host is needed; the rest is under headings you open when needed.
- Username/password (kept in the iOS Keychain / Android Keystore), a custom client ID with an optional random suffix, and keep-alive, clean-session and session-expiry settings
- **TLS:** a private CA, mutual TLS with a client certificate and key, or an option to allow self-signed certificates. **Load certificates from files**: PEM (`.pem`/`.crt`/`.key`, including combined files), DER (`.der`/`.cer`) and **PKCS#12 (`.p12`/`.pfx`)** bundles with a password.
- **Last Will & Testament**
- **Automatic reconnect** with exponential back-off. Wrong credentials are not retried, and a connection that keeps being closed is explained (usually two clients with one client ID) with a one-tap fix. It resubscribes after reconnecting and retries right away when the app returns to the foreground.
- **Connection check**: when a connection fails, "Diagnose" runs DNS → TCP → TLS → WebSocket → MQTT → publish/subscribe round trip step by step. It shows timings, the server certificate (subject, issuer, expiry) and ALPN, and explains what's wrong in plain language: wrong port, untrusted CA, hostname mismatch, TLS on a plain port, rejected credentials or client ID, missing client certificate, or ACLs that block topics. The report can be copied to share, by default with host, addresses, names and client ID left out. It is available from the error banner, the connection menu and the **Test** button in the connection editor (which checks unsaved changes).
- **Several brokers connected at the same time**, each with its own workspace
- **Cloud and home presets** with setup notes:
  - **AWS IoT Core**: mutual TLS, port 443 via ALPN `x-amzn-mqtt-ca`
  - **Azure IoT Hub**: username derived from the device ID, and a **SAS token generated from the device key on every connect**
  - **HiveMQ Cloud**, **EMQX Cloud**, **Home Assistant** and **local Mosquitto**
  - Custom **ALPN** protocols can be set for any TLS connection.
- Connections can be imported and exported as JSON, or **shared by QR code** from phone to phone. Passwords and keys are never included in exports.
- **Bring your connections along:** import MQTT Explorer's `settings.json` (with its embedded certificates) or an MQTTX data export, from a file or the clipboard. Hosts, ports, transports, WebSocket paths, credentials, client IDs, subscriptions, Last Will, MQTT 5 and TLS options are all carried over. Credentials go straight into secure storage.
- **Remembers the last value of every topic**, so the tree is filled as soon as you reopen the app. Values from before are marked as saved.
- **Dashboard history survives restarts:** topics shown on value, gauge and chart tiles keep up to 24 hours of history (configurable: off, 6 h, 24 h or 3 days, at most 10,000 points each), saved with the last values, so charts still show the last day after the app was closed. It only includes what arrived while the app was running.
- **Stay connected in the background** (Android, optional): an ongoing notification keeps connections alive while you use other apps. Android 15 limits this to 6 hours a day unless you return to the app. iOS doesn't allow long-lived background sockets, so the app reconnects when you return.
- **App icon shortcuts:** long-press the MqttEye icon to jump straight into one of your four most recently used connections. It connects, and opens on the dashboard if the connection has one.
- **Backup and restore everything** (Settings, Backup and export): one file with all connections and their dashboards, names, alerts, decoders, checks, auto-responders and sequences, plus app settings. Passwords and keys are included only if you give a passphrase, encrypted with AES-256-GCM using a key derived from it (PBKDF2-SHA256, 600,000 rounds). Share the file to Drive, Files or email and restore it on another phone.
- **Optional app lock** (Settings, Privacy, off by default): asks for fingerprint, face or the phone's screen lock when the app opens and after it has been in the background for a chosen time (immediately, 1, 5 or 15 minutes). Connections keep running underneath while it's locked.
- **Keep screen on** option, for dashboards on a wall or bench

### Topic tree (MQTT Explorer style)
- A live hierarchical tree with natural sorting, so `sensor2` comes before `sensor10`
- Each row shows the last value, its age, and whether it is live, stored by the broker, saved from an earlier session, or overdue
- Levels that lead to a single topic share a row (`plant/hall-2/pump-07/status`), so deep trees stay readable
- A row lights up when its own topic updates. **Pause** holds the tree still while messages keep arriving
- **Sort** by name, by most recently updated (see what just changed), or by busiest branch
- Filter by any part of the topic path or friendly name; matching branches expand automatically
- **Friendly names:** name a topic or a whole branch (e.g. `zigbee2mqtt/0x00158d0001a2b3c4` → "Kitchen sensor"). The name shows in the tree, stream, topic details, charts and alert notifications, and topics below a named branch read as "Kitchen sensor/temperature".
- **Copy a branch as JSON:** long-press a branch to copy everything below it as one nested JSON object (`{"kitchen": {"temperature": 21.5, "lamp": {"state": "ON"}}}`), for documentation or bug reports
- Long-press a row to name it, copy it, publish to it, pin it, expand everything below it, or **delete retained messages**, either for one topic or for a whole subtree
- `$SYS` topics can be shown or hidden
- **Table view** (Tools, or long-press a branch → "Show as table"): every topic matching a wildcard such as `sensors/+/temperature` or `zigbee2mqtt/+` in one sortable table, with a column per JSON field (tap the suggested fields to add them). Compare 50 sensors at a glance, or sort by battery to find the one that's about to die.
- **Snapshots** (Tools): save the value of every topic (or a filter, optionally retained only), then later see what **changed, appeared or disappeared** since, with a line diff for each change. Useful before and after a firmware update or config change.
- **Map** (Tools): every topic whose payload has coordinates (`lat`/`lon`, `lng`, `latitude`/`longitude` at any depth, or GeoJSON points) as a pin on an OpenStreetMap map, e.g. OwnTracks phones, GPS trackers or a vehicle fleet. Tap a pin to see its recent track and open the topic. Street images are off until you agree, because openstreetmap.org sees which area you look at.
- **Quiet topics** (Tools): every topic sorted by how long it has been silent. "Overdue" learns each topic's usual rhythm and flags the ones that are more than 3× late (e.g. a sensor that reports every 10 s but has been quiet for 5 minutes), plus values only known from the last session. It's the quickest way to find a device that went offline.

### Industrial payloads
- **Sparkplug B**: payloads on `spBv1.0/...` topics are decoded from Protobuf automatically. Metric names come from the NBIRTH/DBIRTH messages, so DATA messages that only carry aliases still show readable names. Metrics can be charted, diffed and watched like JSON fields.
- **Request rebirth** with one tap: long-press any edge node or device branch under `spBv1.0/…` (or use the topic menu) to send the NCMD `Node Control/Rebirth`, so the node resends its birth certificates with all metric names.
- You can also **publish any Sparkplug B** message by writing it as JSON.
- A **Protobuf** view decodes any binary payload without a schema, showing field numbers with nested messages, strings and numbers.

### Compare topics
- Plot **several topics or JSON fields on one chart**, for example the temperature of every room
- Choose a time window (5 min, 15 min, 1 h or all) and stretch each line to its **own scale** to compare values with different units
- Each series shows its last, min and max values
- Open it from a topic's Chart tab or from Tools, and pin a comparison to the dashboard as a multi-series chart tile

### Record & replay
- **Record a session to a file** (JSON Lines) with an optional topic filter and a 200 MB cap. A red bar shows progress while recording.
- **Recordings** shows each file's duration, message count and size. You can share files or delete them.
- **Open a recording in the explorer** as an offline session, with the tree, stream, charts, diffs and dashboard
- **Replay a recording to a connected broker** at 1×, 10×, 100× or maximum speed, keeping the original timing, topics, QoS and retain flags. Useful for reproducing bugs and feeding test systems.

### Custom decoders
- Turn proprietary payloads into JSON without writing code:
  - **Binary struct**: integer, float, boolean, hex, ASCII and skip fields, with byte order, scale and offset. The bytes can come from the raw payload, hex or Base64 text, or **a Base64/hex field inside JSON**, as in LoRaWAN/TTN uplinks.
  - **Delimited text** (CSV-like), **regex with named groups** or **key=value** pairs
- Decoded values flow into every view: tree, charts, diffs, the dashboard and alerts
- The editor shows a live preview against the latest matching message, and edits re-decode data already on screen

### Topic details
- **Value:** JSON as a tree to fold, with each changed field marked with its previous value. Tap a field to chart it, or copy its value or path. Also Text, **Hex dump**, Base64 and Protobuf views. Also shows metadata (QoS, retain, size, type) and **MQTT 5 properties**: user properties, content type, response topic, correlation data and expiry.
- **Compressed and compact binary payloads:** gzip and zlib payloads are unpacked automatically; **CBOR** and **MessagePack** maps are decoded to JSON automatically (arrays and other values via the CBOR / MessagePack view chips), so fields work in charts, tiles, tables and alerts.
- **Images:** JPEG, PNG, GIF, WebP and BMP payloads are shown as pictures (tap to zoom), whether sent as raw bytes (Frigate, ESP32-CAM) or as base64 text or `data:` URIs.
- **Readable timestamps:** numbers that look like Unix timestamps (seconds, ms, µs or ns) get the local date written next to them, e.g. `"ts": 1727262000,  // 2024-09-25 11:00:00`. A payload that is just a timestamp shows the date and how long ago it was. Can be turned off in Settings.
- **History:** the last 1,000 messages of each topic (20 to 10,000 in Settings, within 96 MB for all) with size, time since the previous message and a changed/unchanged marker. Long-press any two messages to compare them.
- **Chart:** starts with the field that changes, and leaves gaps where data is missing. Plots numbers, booleans (`true`/`ON` = 1) and **any numeric field inside JSON** (for example `sensor.temperature` or `values[0]`). Shows min, max and average, with a stepped mode.
- **Diff:** a line diff of the last two payloads, or any two you pick, with JSON pretty-printed so changed fields line up
- **Timing:** average, minimum and maximum interval between messages, and the message rate
- Export a topic's history as CSV

### Live stream
- Every message received and published, newest first, colored by topic
- Filter by text or by **MQTT wildcard** (`a/+/c`, `x/#`), optionally searching payloads too. You can also filter by direction and show only retained messages.
- **Pause** freezes the view while messages keep arriving, and jumps to a topic and back keep your place
- Export as **JSON or CSV** through the share sheet. Passwords, personal data, positions and addresses are hidden unless you choose the original, with a preview of what is hidden. Histories and recordings work the same way.

### Publish
- Topic autocomplete from topics you've already seen
- Text, **JSON** (checked before sending, with pretty-print and minify), **Hex**, **Base64** or **Sparkplug B** payloads
- QoS 0/1/2 and retain
- MQTT 5 user properties, content type, response topic, correlation data and message expiry
- **MQTT 5 request/response:** "Send request & wait for reply" fills in a unique response topic and correlation ID, subscribes to the response topic only while waiting, and shows the matching reply with its round-trip time. Received requests have a **Reply** action that pre-fills the response topic and correlation data, so you can act as the responder.
- **Placeholders:** `{{timestamp}}`, `{{iso}}`, `{{counter}}`, `{{uuid}}`, `{{random:min:max}}` and `{{randomInt:min:max}}`
- **Simulate devices:** `{{sine:period:min:max}}`, `{{ramp:period:min:max}}`, `{{walk:start:step:min:max}}` (a random walk that continues between sends), `{{choice:on|off|idle}}` and `{{bool:probability}}`. Combined with repeat publishing or sequences, e.g. `{"temp": {{sine:600:18:24}}, "door": "{{choice:open|closed}}"}`, this fakes realistic sensors for testing dashboards and alerts.
- **Repeat publishing** at an interval. The message is fixed when it starts, so editing the form never changes what is sent
- **Payload checks** (Tools): say what payloads on a topic filter should look like (valid JSON, maximum size, and per JSON field: required, type, min/max, allowed values) and every incoming message is checked. The checks screen shows pass/fail counts and the latest problems, failing topics get a banner in their details, and a check can raise an alert. **Learn from data** fills the fields in from the messages already received.
- **Auto-responders** (Tools): let the app play a device or service while you test. When a message matches a rule (topic filter plus an optional JSON-field condition, like alerts), it publishes a reply after an optional delay. Reply topics and payloads can use `{{topic:1}}` (a topic level), `{{payload}}`, `{{field:cmd}}`, `{{value}}` and all placeholders, and an empty reply topic answers MQTT 5 requests on their response topic with the same correlation data. The app ignores the echo of its own replies, and pauses a rule that fires more than 20 times a second, so a rule can't loop.
- **Sequences:** saved lists of publishes with pauses in between ("set mode, wait 2 s, trigger, wait 5 s, reset"), run once, several times or until stopped, with placeholders like `{{counter}}`, for repeatable device tests. They keep playing while you look at other tabs, and the progress shows on the Publish tab.
- **Saved messages** and a list of recent ones with their delivery state, to send or load again

### Dashboard
- Build a grid of tiles for monitoring and control, like MQTT Dash or IoT MQTT Panel:
  - **Value**: big number or text, with unit, trend line and age
  - **Gauge**: dial between a min and max
  - **Chart**: history of a numeric value
  - **Switch**: on/off with configurable payloads and optimistic state
  - **Button**: publishes a fixed payload
  - **Slider**: publishes a number
  - **Text input**: type and send
  - **Image**: the latest picture on a topic, e.g. a camera snapshot
- Tiles can read a **JSON field** (for example `state` or `sensor.temperature`) and publish to a separate command topic, using a template such as `{"brightness": {{value}}}`
- **Conversion** on value, gauge and chart tiles: multiply/add and fixed decimals, with presets for °C → °F, °F → °C, ÷1000 and 0–1 → %. A raw `3712` from an ADC can show as `3.71 V` without writing a decoder.
- Control tiles give a small vibration when they send, and can **ask before sending** (for doors, locks or pumps, where a mistaken tap matters)
- **Several dashboard pages** per connection (e.g. Living room, Garage): add pages with the icon above the tiles or in edit mode, switch with the chips, long-press a chip to rename or delete it (its tiles move to the first page), and pick a tile's page in the tile editor. Kiosk mode can switch pages too.
- **Kiosk mode** (full-screen button on the dashboard): for a wall-mounted tablet or a workbench. It hides the system bars, keeps the screen on, shows the connection status and a clock, and blocks the back button; hold the clock to leave. Switches, buttons and sliders keep working.
- **Set up devices automatically** (Tools): reads **Home Assistant MQTT discovery**, **Zigbee2MQTT** (`bridge/devices`) and **Tasmota** discovery, lists each device with its sensors, switches, lights, sliders and buttons, and adds the ones you tick as ready-made tiles (correct topics, JSON fields, units, on/off payloads and ranges). Topics named only by an IEEE address or device ID get the device's name. One tap subscribes to the discovery topics if needed.
- Switch tiles can use different values for the command and the reported state (e.g. send `{"state": "ON"}`, read `ON`)
- Tiles warn when their topic isn't covered by a subscription. "Add to dashboard" on any topic makes a value tile.

### Alerts
- Rules such as *"notify me when `sensors/+/temperature` > 30"*, *"when `status` equals `offline`"*, *"when the value changes"*, *"on any message"* or *"no message for 5 minutes"* (counting only time the app was connected). Rules can match wildcard topics and JSON fields.
- A snackbar appears while you're in the app, and a system notification when it's in the background. On Android, combine this with *Stay connected in background* to be alerted while you use other apps.
- Each rule has a cooldown per topic and can ignore retained messages, so reconnecting doesn't flood you. Each connection keeps an alert history, and a bell badge shows unread alerts.

### Statistics
- Uptime, ping latency and reconnect count
- Messages and bytes in and out, message rate with a 60-second graph, and the busiest topics
- A **connection log** of connects, disconnects, errors and subscription acks and rejections
- **Broker statistics from `$SYS`**: version, uptime, connected clients, subscriptions, retained messages, message and data rates, and heap, with small trend lines. Works with Mosquitto's layout and EMQX's `$SYS/brokers/<node>/…`. Since `#` doesn't include `$SYS` topics, Statistics offers a one-tap `$SYS/#` subscription.

### Subscriptions
- Add, edit, enable, disable and remove subscriptions while connected. Each one shows its broker status (receiving, waiting, or refused, which the Topics tab also says) and how many topics it matches.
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
  services/    MQTT transport (3.1.1 + 5.0, demo), broker session (state
               machine, reconnect, delivery tracking, publish rules),
               diagnostics, profile store, settings, export
  ui/          Theme, screens and widgets
tool/
  test_broker/ Mosquitto for the integration tests
  load/        Load measurements with the real app
```

- `MqttTransport` hides the differences between the [`mqtt_client`](https://pub.dev/packages/mqtt_client) and [`mqtt5_client`](https://pub.dev/packages/mqtt5_client) packages behind one interface. It works around several library issues: `wss://` ignoring a private CA with MQTT 5, `socketTimeout` shortening the CONNACK wait, refused QoS 2 messages reported as accepted, and a receive buffer that froze the app at high rates (see `PacketFramer`).
- `BrokerSession` owns one connection. It handles reconnect with back-off, the topic tree, a bounded message stream, stats, the event log and Sparkplug alias tracking. UI updates are batched to about 8 per second, and tabs you aren't looking at don't rebuild. Histories and the stream are limited in messages and in bytes; see [performance](docs/performance.md).
- Connection details are stored in `shared_preferences`. **Passwords and private keys** are stored in secure storage and never exported.

## Translations

The app speaks English, Simplified Chinese and Malay. It follows the phone, or the choice under Settings, Language. Topics, payloads, protocol names (QoS, Client ID, `$SYS`) and exported files are never translated. The Chinese and Malay texts were written by an AI and **have not been read by a native speaker yet**.

Texts are managed with Flutter's `gen-l10n`; English in `lib/l10n/app_en.arb` is the template. Use `context.l10n.someKey` in widgets and the global `l10n` elsewhere (both from `lib/l10n/l10n.dart`). Never decide anything by a translated text. To add a language:

1. Copy `app_en.arb` to `app_<code>.arb`, translate the values and run `flutter gen-l10n`.
2. Add it to `appLanguages` in `lib/l10n/l10n.dart`.
3. For the systems: `android/app/src/main/res/xml/locales_config.xml`, and on iOS `CFBundleLocalizations` in `Info.plist` plus an `InfoPlist.strings` with the permission texts.

`test/l10n_test.dart` checks that every text exists in every language with the same placeholders, and `test/layout_test.dart` that the screens fit.

## Release signing (Android)

Release builds use the debug key unless you provide your own:

1. Create a key once:
   `keytool -genkey -v -keystore ~/mqtteye-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. Either create `android/key.properties` (it's git-ignored):
   ```
   storeFile=/home/you/mqtteye-upload.jks
   storePassword=...
   keyAlias=upload
   keyPassword=...
   ```
   or, for CI, add these repository secrets: `MQTTEYE_KEYSTORE_BASE64` (the output of `base64 -w0 mqtteye-upload.jks`), `MQTTEYE_KEYSTORE_PASSWORD`, `MQTTEYE_KEY_ALIAS` and `MQTTEYE_KEY_PASSWORD`.

CI then publishes a signed APK and a Play Store `.aab` as build artifacts.

## Tests

```bash
flutter test --exclude-tags integration,screenshots   # unit + widget tests

# End-to-end tests against a real Mosquitto broker (TCP, TLS, WS, WSS, auth,
# refused topics),
# for both MQTT 3.1.1 and 5.0:
eval "$(tool/test_broker/start.sh)"
flutter test test/integration

# Regenerate the screenshots in docs/screenshots:
MQTTEYE_SCREENSHOTS=1 flutter test test/screenshots --update-goldens
```

CI (`.github/workflows/ci.yml`) tests each change once, on Linux: a pull request on every push to it, and the default branch when something lands there. A branch without a pull request isn't tested by itself. Android and iOS builds are slow, and on a private repo macOS minutes count 10×, so they only run when started by hand (**Actions → CI → Run workflow**, with an option to include iOS) or for a `v*` tag. A test APK is kept for 3 days, the APK and AAB of a tag for 90 days.

Before a release, go through the [checklist for real phones](docs/device-acceptance.md).

The app icon and splash screen are generated from `assets/icon/` with `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.

## Fonts

IBM Plex Sans and IBM Plex Mono, © IBM Corp., under the SIL Open Font License ([assets/fonts/OFL.txt](assets/fonts/OFL.txt)). They are part of the app; nothing is downloaded.
