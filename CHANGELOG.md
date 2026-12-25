# Changelog

## Unreleased: product overhaul

The reasons and evidence are in [docs/ux-review.md](docs/ux-review.md).

### Safety
- Read-only connections that never publish, enforced below every feature.
- Production connections, marked in red, that ask before publishing.
- Delivery states taken from the broker's answers: sent, waiting, acknowledged, refused, no answer, unknown.
- Fixed: repeat publishing sent half-typed edits. The message is now fixed when it starts.
- One bar on every tab for repeats, sequences, responders and replays, with one Stop.
- Clearing a retained message always says what it does and asks first.

- "Don't ask again" on production covers single messages for five minutes, shows the time left and can be ended. Replays, commands, sequences and replies always ask, and the question shows what will be sent.

### Reliability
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
- JSON as a tree to fold, changed fields marked, values and paths to copy.
- Charts start with the field that changes and leave gaps where data is missing.
- Jumps between a topic, its messages in the stream, and the tree.

- Alerts can report silence: "no message for 5 minutes".
- History holds still while you scroll or pick messages.
- Lists show measurements before timestamps, and long topics keep their end.

### Look
- A new, quieter theme with checked contrast in light and dark.
- No overflowing screens at 320 dp, in landscape or at 200 % text size, checked by a test of 33 screens in five sizes.

### Privacy
- Deleting a connection deletes its saved values, history and snapshots, and offers to delete its recordings.
- Settings shows what is stored on the device and can delete each kind.
- Optional: hide the app's content in the app switcher.
- Copied connection reports leave out hosts, addresses and names.
- Map images are off until you agree. Android backups no longer include the app's data.

### Changed behaviour to know about
- "Statistics" is now under Tools.
- The map shows no streets until allowed once.
- Android no longer copies app data to a new phone. Use Settings, Backup.
