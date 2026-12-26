# Privacy and stored data

MqttEye has no account, no analytics and no server of its own. It connects to
the brokers you add, and to openstreetmap.org if you allow map images.

## What is stored on the device

| What | Where | Deleted by |
| --- | --- | --- |
| Passwords, private keys, PKCS#12 files, SAS keys | iOS Keychain or Android Keystore encryption | Deleting the connection |
| Connections, dashboards, saved messages, alerts, checks and other rules | App preferences, not encrypted by the app | Deleting the connection |
| Last value of every topic, dashboard history | Files in the app's private folder | Deleting the connection; Settings, Saved data; turning off "Remember last values" |
| Snapshots | Files in the app's private folder | The same, or one by one |
| Recordings | Files in the app's private folder | One by one; Settings; offered when deleting the connection |
| Drafts, filters, stream, history, list of published messages | Memory only | Closing the app |

The private folder is protected by the system's sandbox and device encryption.
MqttEye does not encrypt these files itself. On a rooted or jailbroken device
they can be read.

iOS may keep Keychain entries when an app is deleted. Delete the connections
first if the phone changes hands.

If the device refuses to store a password, the app says so; the password then
lasts until the app is closed. *Reset* on the connections page then empties the
broken storage and saves what the app still knows. If a stored password can't be read any more,
the connection says so.

## What leaves the device

- **Copied connections and QR codes** never contain the connection's passwords
  or keys. They do contain host names, user names, topics and saved messages.
  Passwords found inside saved messages, dashboard tiles, sequences, replies
  and the last will are replaced; like every search, this can miss one. Auto-responders of a
  connection someone else gives you arrive switched off.
- **Backup** contains passwords and keys only if you set a passphrase of at
  least 10 characters (AES-256-GCM, key from PBKDF2-SHA256 with 600,000
  rounds). Everything else in the file can be read by anyone who has it,
  including saved messages as they are. Restoring a backup without passwords
  keeps those on the device.
- **Connection reports** leave out host, addresses, user, client ID and
  certificate names unless you choose to include them.
- **Exported messages, histories and recordings** can hide passwords, keys,
  e-mail addresses, phone numbers, coordinates, street and network addresses,
  host names, number plates, serial numbers, anything binary and words you
  list. This is on by default. A
  preview shows what will be hidden before anything leaves, and including the
  original is a separate, deliberate choice. The data in the app is not
  changed. **Hiding works by names and patterns: it can miss things**, for
  example a secret in a field called `x1`. Look at the preview.
- **The clipboard** can be read by other apps, and may be synchronised to your
  other devices. MqttEye does not clear it.
- **Map images** come from openstreetmap.org, which sees the area you look at
  and your IP address, not your topics or values. Off until you allow it.
- **Android backups and device transfers** leave out the app's data. **iPhone
  backups** leave out saved values, snapshots and recordings, but may include
  the list of connections and rules, without passwords.

## Screen and app lock

- *App lock* covers the app until you unlock it. It does not encrypt anything,
  and connections go on underneath.
- *Hide content in the app switcher*: on Android it also blocks screenshots and
  screen sharing. On iOS a blank page covers the app when you leave it;
  screenshots can't be prevented there.
- Alert notifications are marked as private: with the usual system settings a
  locked phone hides topic and value. With *App lock* or *Hide content* on,
  they never contain them.
