# Physical-device acceptance checklist

No phone or tablet has run this version. This list is what stands between
"passes on a build machine" and "ready for people". It takes one person about
half a day with one Android phone and one iPhone, plus one night for the
background part.

**Legend.** *Verified here* means it was run on a Linux machine, by an
automated test or in the desktop build of the same Dart code. *Device only*
means nothing of it has been checked.

## What is already verified, and how

| Behaviour | Evidence |
| --- | --- |
| Connect, subscribe, publish, QoS 0/1/2, MQTT 3.1.1 and 5, TCP, TLS, mutual TLS, WebSocket, login, refused topics | Integration tests against Mosquitto 2 |
| MQTT 5 with a slow broker, large messages on a slow line, a line that goes dead | Integration tests through a throttled or silent connection |
| Read-only and production rules on every publishing path | Unit and widget tests; tried by hand in the desktop build |
| Delivery states, repeats, sequences, replays, reconnect logic | Unit tests with a simulated and a real broker |
| Layout in five sizes, 200 % text, button sizes, labels for screen readers, three languages | `layout_test` |
| Redaction of exports, backup encryption, secrets left out of exports | Unit tests |
| Bursts of 5,000 msg/s, 50,000 topics, 1 MB payloads; 1,000 msg/s for 30 minutes | Desktop release build |
| Android and iOS projects compile | CI, on request. The iOS build is unsigned |

## What only a device can show

Fonts, touch, the keyboard, permissions, system notifications, background
rules, fingerprint and face, camera, secure storage, battery, mobile networks.
Everything below is **device only** unless a line says otherwise.

## Preparation

1. **Devices.** Android: one phone with Android 15 or newer, if possible one
   from Samsung or Xiaomi (they end background apps early), and one with
   Android 13 or older. iOS: one iPhone with a current iOS, ideally the
   smallest you support. iOS 15 is the oldest version the app installs on.
2. **Builds.** Android: Actions, CI, Run workflow, then install the APK from
   the run's artifacts. iOS: Actions builds without a signature; to install,
   open `ios/Runner.xcworkspace` in Xcode with your own team.
3. **Brokers.** A test broker you can stop and start, reachable by Wi-Fi:
   `tool/test_broker/start.sh` listens on this computer only, so for phones run
   Mosquitto with `listener 1883 0.0.0.0` on a private network. Also have one
   with TLS and a public name (HiveMQ Cloud is free). Do **not** use a real
   production broker for this.
4. **Watch the wire.** Keep `mosquitto_sub -h <broker> -t '#' -v -F '%I %q %r %t %p'`
   open on a computer. What it shows counts, not what the app says.

Write down for each line: device, system version, pass or fail, and what
happened. A failed line marked **Must** blocks a release.

## A. Both systems

### Installing and first use
| # | Do | Expect | |
| --- | --- | --- | --- |
| A1 | Install and open in light and in dark mode | Icon and splash screen sharp, no white flash in dark mode | |
| A2 | Tap *Try the demo* | Values move within a second | |
| A3 | Add your broker by typing only its host, using the phone's own keyboard | The keyboard doesn't capitalise or correct the host; the field stays visible above the keyboard; *Connect* can be reached | Must |
| A4 | Paste `mqtts://user:password@host:8883` into the host field | The form is filled in; the password is hidden | |
| A5 | Force-quit and reopen, then restart the phone and reopen | Connection and password still there; it connects without asking | Must |

### Publishing safety (watch the wire)
| # | Do | Expect | |
| --- | --- | --- | --- |
| A6 | Read-only connection: try to publish from every tab, a dashboard tile, a sequence | Nothing arrives | Must |
| A7 | Production connection: tap *Publish* twice, very quickly | One question; at most one message arrives | Must |
| A8 | Production connection: put a thumb on switches and sliders while scrolling the dashboard | No command is sent without a question | Must |
| A9 | Start a repeat, lock the phone, wait 10 seconds, unlock | The bar tells the truth about whether it still runs; the wire agrees | Must |
| A10 | Publish with QoS 1 and turn on flight mode at once | "Waiting", then "Unknown", never "Acknowledged" | Must |

### Networks
| # | Do | Expect | |
| --- | --- | --- | --- |
| A11 | Walk out of Wi-Fi range (or turn Wi-Fi off) while connected | Shown as not connected within about 1.5 × keep-alive (60 s by default); connects over mobile data if the broker is reachable there | Must |
| A12 | Turn on flight mode for 2 minutes, then off | Reconnects by itself; topics are not called overdue for the time offline | Must |
| A13 | Turn on a VPN, then off | Reconnects | |
| A13b | Watch a topic, switch Wi-Fi off and on, or change to another Wi-Fi | "Connection lost" appears at the bottom and the page does not move; connected again within about 10 seconds of the network's return. Write the time down | Must |
| A13c | Pull the broker's network cable for 5 minutes, app open | Tries at least every 10 seconds the whole time; connects soon after the cable is back | |
| A14 | Stop the broker for a minute (production connection, with auto-responders and *Don't ask* on) | Clear message, reconnects, subscriptions work again; replies are off and publishing asks again | Must |
| A15 | Two phones with the same fixed client ID | Both explain it and offer a new ID | |
| A16 | On a weak mobile connection, publish a picture of 2–3 MB with QoS 1 after a minute of silence, with MQTT 3.1.1 and with 5 | "Waiting", then "Acknowledged"; the connection stays | Must |
| A16b | IPv6-only mobile network (many carriers) | Connects by host name | |

### Touch, keyboard, screen
| # | Do | Expect | |
| --- | --- | --- | --- |
| A17 | Use the app for 10 minutes with one hand | Note every button missed or hit by accident | |
| A18 | Long-press topics, messages and fields | Menus open; no accidental scrolling | |
| A19 | Scroll the topic tree at about 100 messages a second | Smooth; rows don't jump away from the finger | |
| A20 | Rotate on every tab with text typed in | Nothing is lost | |
| A21 | System text size at maximum, and bold text | Everything readable; nothing cut that matters | |
| A21b | *Compact rows* on and off (Settings), in the sun and with one hand | Compact rows can still be hit; note which one you kept | |
| A21c | The system's high-contrast setting (iOS: Increase Contrast) | Fields get an outline | |
| A22 | Notch, punch hole, gesture bar, foldable or tablet split screen | Nothing covered | |

### Screen reader
| # | Do | Expect | |
| --- | --- | --- | --- |
| A23 | TalkBack or VoiceOver: add a connection, open a topic, publish, answer the production question | Possible without looking; every control has a name; changes in connection state are announced or easy to find | Must |
| A24 | The same with 20 changing topics on screen | The reader isn't interrupted constantly | |

### Languages
| # | Do | Expect | |
| --- | --- | --- | --- |
| A25 | Set the phone to 简体中文, then Bahasa Melayu | App follows; permission questions, notifications and the background notice too | |
| A26 | Set only the app's language (iOS: Settings, MqttEye, Language. Android 13+: App info, Language) | App follows, the rest of the phone doesn't | |
| A27 | A native speaker reads the main screens for ten minutes | Notes on wording. **No native speaker has read the translations** | Must before promoting a language |

### Private data
| # | Do | Expect | |
| --- | --- | --- | --- |
| A28 | Turn on the app lock; leave and return; kill and reopen | Asks for face, finger or code; content is never visible first; a cancelled question keeps it locked | Must |
| A29 | Turn on *Hide content in the app switcher* and open the switcher | Blank page | |
| A30 | Export messages with *Hide sensitive information*, send them to yourself, open the file | Matches the preview; the originals in the app are unchanged. Also search the file for names, plates and hosts of your own site: anything left is worth reporting | Must |
| A31 | Share with *Original* | Clearly your own choice; the file contains everything | |
| A32 | Back up with a passphrase, restore on the other system | Connections work, with passwords. Creating and opening take a few seconds with a progress message; **write down how long**. The figure exists only for a computer (4 s) | Must |
| A33 | Scan a connection's QR code with the second phone | Added without a password; camera permission is explained; refusing it is handled | |

### Load and battery
| # | Do | Expect | |
| --- | --- | --- | --- |
| A34 | 1,000 msg/s for 10 minutes: `python3 tool/load/publish.py` from a computer | Usable; note heat and whether it falls behind | |
| A35 | Your usual traffic for 4 hours with the screen off (Android with background connection) | Memory level (Android: developer options, Memory; iOS: Xcode) and battery use you'd accept. Write the numbers down: **no figure exists yet** | |
| A36 | Record for an hour, then open the recording | Complete; opens in reasonable time | |
| A37 | Outdoors or under bright light, one hand, once with *More contrast*: find out which of ten topics stopped sending, then publish a command | Readable; everything needed is within reach of the thumb; *topics need attention* names the right one | |
| A38 | The same with a real plant or home for an hour, without touching it | No false *needs attention*. Note every wrong one with how often its topic sends | Must |

## B. Android only

| # | Do | Expect | |
| --- | --- | --- | --- |
| B1 | Create an alert | Asks for notification permission at a moment that makes sense | |
| B2 | Refuse it | The app says that alerts will only be seen inside the app | Must |
| B3 | Turn on *Stay connected in the background*, leave the app for 1 hour with the screen off, unplugged | Notice stays; the alert arrives within seconds of the message | Must |
| B4 | The same overnight (8 hours), once also with the broker stopped for 5 minutes | **Android 15 and newer allow this kind of service 6 hours a day.** Expected: a notification says that it stopped, not silence. The stopped broker is reported after 2 minutes | Must |
| B5 | The same with the maker's battery saver on (Samsung, Xiaomi, Huawei, Oppo) | Write down after how long it ends, and what must be switched off | |
| B6 | Swipe the app away from the recent apps | The connection ends and its notice disappears | |
| B7 | Read an alert on the lock screen, with the system's sensitive content hidden; then with *App lock* on | Topic and value hidden there; with *App lock* the notification never names them | Must |
| B8 | Back gesture from every screen, and with unsaved changes | Goes back one step; asks before losing input | |
| B9 | Long-press the app icon | Shortcuts open the right connection | |
| B9b | With *App lock* on, use such a shortcut | Nothing connects before the app is unlocked | Must |
| B9c | Change or remove the phone's screen lock, restart, open the app | Passwords still work, or the app says they are lost and *Reset* on the connections page makes saving work again | Must |
| B10 | Update over the previous version | All connections, passwords and dashboards still there | Must |

## C. iOS only

| # | Do | Expect | |
| --- | --- | --- | --- |
| C1 | First connection to a broker in the Wi-Fi | iOS asks for access to the local network with the explanation; after *Don't Allow*, the app explains where to change it | Must |
| C2 | Leave the app for 10 seconds, 1 minute, 10 minutes; return | Reconnects within a few seconds; never shows "Connected" with old values | Must |
| C3 | Create an alert, leave the app, trigger it | **No notification: iOS stops the app.** Check that the app told you so when the alert was created | Must |
| C4 | Face ID with app lock, also after five failed attempts | Falls back to the code | Must |
| C5 | Share an export by Mail, Files and AirDrop; on an iPad too | Share sheet opens in the right place | |
| C6 | Swipe back from the left edge on every screen, and with unsaved changes | Works; asks before losing input | |
| C7 | Load a `.p12` file from Files | Connects with it | |

## Result

| | Android | iOS |
| --- | --- | --- |
| Device and system | | |
| Date, tester | | |
| *Must* lines failed | | |
| Decision | | |
