# Changelog

## Unreleased: product overhaul

The reasons and evidence are in [docs/ux-review.md](docs/ux-review.md).

### Troubleshooting on site
- **What needs attention, without searching:** topics that fell silent, send broken JSON or fail a check are counted below the tree, marked on closed branches, and listed with the time it began. Silence counts only where messages came at a steady rate before.
- History shows all messages, only changes, or the changes of one field, and marks broken ones. 1,000 messages per topic are kept by default (was 200), up to 10,000.
- The stream search takes several words and looks in topics, names and payloads: `valve open`.
- After publishing, one tap shows what comes back.
- Topic pages name the full topic above every tab.
- The connection recovers faster: at most 10 seconds between attempts while the app is open, and at once when the network returns.
- Sending, saving and exporting large data no longer freezes the screen.

### Safety
- Read-only connections that never publish, enforced below every feature.
- Production connections, marked in red, that ask before publishing.
- Delivery states taken from the broker's answers: sent, waiting, acknowledged, refused, no answer, unknown.
- Fixed: repeat publishing sent half-typed edits. The message is now fixed when it starts.
- One bar on every tab for repeats, sequences, responders and replays, with one Stop.
- Clearing a retained message always says what it does and asks first.

- "Don't ask again" on production covers single messages for five minutes, shows the time left and can be ended. Replays, commands, sequences and replies always ask, and the question shows what will be sent.

- Editing a connection stops whatever is publishing, and until the new address applies the protection of the old broker counts too. Permissions given for production end when the connection does. Retained messages always ask.
- Checking a connection no longer logs in with the ID of the open one, and never sets off its last will.
- Auto-responders in an imported connection arrive switched off.

### Reliability
- A connection that is dead without having been closed is noticed when the app is opened and before publishing.
- Fixed: MQTT 5 connections failed when the broker took more than a second to answer, and the broker was not told the keep-alive.
- Fixed: a busy or briefly paused app could take a live connection for dead.
- Edited subscriptions apply at once. Corrected settings are tried at once.
- On Android the app says when the system ends the background connection, and when a broker with alerts can't be reached for two minutes. On iOS it says that alerts only come while it is open.
- Restoring a backup without passwords keeps the stored ones. Connections that can't be read are kept and reported instead of dropped.
- Fixed: with a full disk a recording claimed to continue, and Stop hung. Recordings cut off by a crash can be opened.
- Topics are no longer called late or overdue for time the app was not connected.
- A connection that worked before is retried when there is no network at the start.
- Fixed: the app froze when about 5,000 messages a second arrived.
- Fixed: history had no limit in bytes and could use up the memory.
- Fixed: MQTT 5 connections that dropped showed a programming error.
- Fixed: Table view crashed when the topic filter was empty.
- Two clients sharing a client ID are recognised, with a one-tap fix. Wrong credentials are no longer retried.
- The app says when messages, topics or history are left out, and when it falls behind.

### Finding your way
- **Tools** replaces the Stats tab and gathers what was in a 13-entry menu.
- Tap the broker's name to switch brokers. Drafts, filters, tab and expanded topics are kept for each.
- An offline demo, and an explanation before a public broker is added.
- A connection editor that starts with the host, understands pasted URLs, checks certificates and asks before throwing edits away.

### Exploring
- Levels with a single topic share a row. Rows tell live, stored, saved and overdue values apart.
- Pause for the topic tree as well as the stream.
- Integers of any length are shown, compared and laid out digit by digit. "Pretty print" and "Minify" no longer round them.
- JSON as a tree to fold, changed fields marked, values and paths to copy.
- Charts start with the field that changes and leave gaps where data is missing.
- Jumps between a topic, its messages in the stream, and the tree.

- Alerts can report silence: "no message for 5 minutes".
- History holds still while you scroll or pick messages.
- Lists show measurements before timestamps, and long topics keep their end.

### Look
- An own look: IBM Plex type, filled fields, one send bar, payloads as names and values, messages about the connection at the bottom where they move nothing.
- Comfortable or compact rows, and optional stronger contrast.
- MQTT's words explained where they occur.
- Checked contrast in light and dark.
- No overflowing screens at 320 dp, in landscape or at 200 % text size, checked by a test of 33 screens in five sizes.

### Languages
- Simplified Chinese and Bahasa Melayu next to English, everywhere including notifications and permission questions. No native speaker has checked them yet.

### Privacy
- Messages, histories and recordings are shared with sensitive information hidden, after a preview. Sharing the original is a separate choice. The data in the app does not change.
- Copied connections and QR codes no longer carry passwords inside saved messages and dashboard tiles. Where one was left out, the app asks before sending.
- If the phone's secure storage breaks, the app says so and can reset it.
- Backups need a longer passphrase and use a stronger key.
- With app lock or hidden content, notifications don't say what happened.
- Deleting a connection deletes its saved values, history and snapshots, and offers to delete its recordings.
- Settings shows what is stored on the device and can delete each kind.
- Optional: hide the app's content in the app switcher.
- Exports also hide number plates, host names, people named by role ("Driver …") and, once a name is known, every mention of it. The search can still miss things: look at the preview.
- Copied connection reports leave out hosts, addresses and names.
- Map images are off until you agree. Android backups no longer include the app's data.

### Changed behaviour to know about
- Exported times carry their time zone (`+08:00`).
- The stream search includes payloads unless switched off.
- Small brokers open with all topics visible.
- "Statistics" is now under Tools.
- The map shows no streets until allowed once.
- Android no longer copies app data to a new phone. Use Settings, Backup.
