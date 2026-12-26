# MqttEye product and UX review

The first register was written **before** the overhaul on
`claude/product-overhaul` (base commit `d69255b`). Defects found while
building follow (B), then those of separate reviewers (R, and K and H for the
finished version), the ratings and what is still open. File names in the *Status* column are tests.

## How the review was done

* The real app was built for Linux desktop (same Dart/Flutter code as the
  phone builds) and driven with synthetic mouse and keyboard input at
  412 × 892 against a local Mosquitto 2 broker with simulated Home Assistant,
  Zigbee2MQTT, Tasmota, factory and Sparkplug B traffic.
* Layouts were rendered at 320 × 640, 390 × 844 with 200 % text, 844 × 390
  landscape and 1194 × 834 tablet size, recording every Flutter overflow error.
* Every publish path and every file the app writes was traced in the source.
* Suspected defects were reproduced with short probe tests before being listed
  as facts.

This is an **AI review, not usability testing with real people**. It can show
that a label is truncated or a value is wrong. It cannot show how long a new
user hesitates. Nothing here ran on a physical phone.

Severity: **P0** could cause harm or makes a core task unsafe. **P1** misleads
users or breaks a main journey. **P2** is noticeable friction. **P3** is polish.

## Personas and what happened

| Persona | Journey attempted | Result before the overhaul |
| --- | --- | --- |
| Beginner | Install → first message | Two competing "add" buttons, then a form showing 20+ expert fields. Pasting `mqtt://host:1883` is rejected instead of understood. No way to try the app without a broker. |
| Home Assistant user | Find a device, see what changed | Works, but at only ~6 msg/s most of the tree flashes solid blue. JSON can't be folded and a field's path can't be copied. |
| IoT developer | Publish and confirm | Snackbar says "Published" as soon as bytes are handed to the library, at every QoS. PUBACK is ignored. |
| Industrial engineer | Sparkplug B node | Decoding is good. `NBIRTH`/`NDATA` for one node are unrelated entries. Nothing prevents commands to a live plant. |
| Production support | Incident from a phone | Broker name truncated to a few letters. A power button disconnects with one tap. Drop reasons are generic. |
| Power user | Several brokers | Must return to the connection list to switch, which also throws away the publish draft and filters. |

## Inventory

**Screens:** connections, connection editor, connection check, QR show/scan,
backup, settings, recordings (list, detail/replay), workspace (Topics, Stream,
Publish, Dashboard, Stats), topic detail (Value, History, Chart, Diff), message
sheet, publish sheet, subscriptions, alerts (rules, history), sequences,
auto-responders, payload checks, decoders, compare, table, map, quiet topics,
snapshots, device setup, tile editor, kiosk, app lock.

**Entry points to the workspace's 13 secondary tools:** one flat, unordered
overflow menu, plus three app bar icons. Recordings are only reachable from the
connections screen, although they are created inside a workspace.

**Paths that can publish (all reviewed):** publish form, publish sheet, repeat,
saved message "send now", sequences, auto-responders, dashboard buttons/
switches/sliders, retained delete (one, subtree), Sparkplug rebirth, MQTT 5
request, recording replay, last will (by the broker), and the connection
check's round trip. All but the last two go through `BrokerSession.publish`.

## Findings

### P0

| ID | Finding and evidence | Remedy | Accepted when | Status |
| --- | --- | --- | --- | --- |
| S1 | **Repeat publishes half-typed edits.** The repeat timer re-reads the form on each tick. Probe: repeating to `plant/line3/set` while retyping the topic sent a message to `plant`. | Freeze the message when repeat starts. | Editing during repeat never changes what is sent; test covers it. | Resolved. `publish_safety_test`: a repeat sends what it started with |
| S2 | **The destination broker can be unreadable.** On a 320 dp phone the title is `H…`; at 412 dp a normal name is cut after 14 characters (`before/small_light_publish.png`). | Slim app bar; name the broker and topic at the publish button. | Broker name readable at 320 dp and beside Publish. | Resolved. Layout test at 320 dp; broker and flags stand at the button |
| S3 | **No protection for production brokers.** One tap on a tile, saved message or retained delete reaches a live plant. | Read-only profiles enforced in the service layer; optional production flag that asks first. | Every publish path is refused for read-only, proven per path. | Resolved, after later reviews found gaps (R1, R2, R12, K1, K3, K21b). Tested per path |

### P1

| ID | Finding and evidence | Remedy | Accepted when | Status |
| --- | --- | --- | --- | --- |
| S4 | **"Published" is claimed without evidence** at all QoS levels (`before/publish-sent.png`). | Track PUBACK/PUBREC/PUBCOMP per message. | QoS 0 never implies acknowledgement; rejected, timed out and unknown are distinct. | Resolved. `delivery_integration_test` against Mosquitto, both versions |
| S5 | **Automated publishing is invisible and has no single stop.** Repeat, sequence, responders and replay each hide on their own screen. | Persistent banner with Stop. | One tap stops everything from any tab. | Resolved. One bar, one Stop; `publish_safety_test` |
| S6 | **Saved message "Send now" sends placeholders literally** (`{{timestamp}}`), unlike the form. | Expand in both. | Same bytes from both paths. | Resolved. Form and saved messages use one function, `buildPublish` |
| S7 | **Publishing an empty retained message deletes the retained value with no warning** from the form, tiles and templates. | Confirm. | Form asks before a retained empty publish. | Resolved. Form, saved messages and tiles ask |
| C1 | **Duplicate client IDs fight forever.** Probe: two clients swapped the connection every second; the log only says "Connection lost". | Detect repeated short-lived connections, explain, slow down. | Banner names the likely cause and offers a new ID. | Resolved. Unit and integration tests with two clients |
| C2 | **MQTT 5 drop shows `LateInitializationError: Field 'disconnectMessage'…`** to the user (probe). | Guard the library access. | No Dart error text in the UI. | Resolved, after H23 |
| C3 | **Failed secret storage is silent.** The password works until restart, then vanishes. | Tell the user. | Save reports the failure. | Resolved in the editor; elsewhere after K8, K17 and K23 |
| C4 | **No way in without a broker**, and public broker chips are added on tap with no notice that anyone can read them. | Offline demo; consent dialog. | Demo opens no socket; public brokers need an explicit yes. | Resolved. Demo test opens no socket; the one-tap start needed R4 |
| C5 | **The editor shows everything at once** and rejects a pasted URL. Leaving discards edits without asking. | Basic fields first; parse URLs; guard unsaved changes. | First connection needs only a host; pasted URL fills the form. | Resolved, after R6 (`host:port`) |
| C6 | **Subscription refusals are easy to miss**: only in the log and subscriptions screen, while Topics says "Waiting for messages…". | Say it where the user waits. | Refused filters shown on Topics. | Resolved. Strip on Topics with Review |
| N1 | **13 tools in a flat overflow menu** (`before/session-menu.png`). | A Tools destination, grouped by task. | Every tool reachable in two taps and labelled. | Resolved. Tools tab |
| N2 | **Leaving a workspace loses the draft, filters, tab and selection.** | Keep view state with the session. | Return to the same tab, draft and filters. | Resolved. `workspace_test`; sheets needed R14 |
| N3 | **No broker switcher.** | Tap the title. | Switch in two taps, state intact. | Resolved. `workspace_test` |
| V1 | **Layouts break with large text**: 14 overflows at 200 %, 7 at 320 dp. | Flexible layouts. | Matrix test reports none. | Resolved. `layout_test`: screens in five sizes and three languages, 307 checks, 0 failures. Protection on small screens needed H17, H25 |
| V2 | **Update flash covers the tree**, hiding which value changed. | Mark only the row that received a message, and quietly. | Parents don't flash; reduced-motion respected. | Resolved. Only the row itself, 0.6 s, off with reduced motion |
| E1 | **"Retained: No" is stated for live updates of a retained topic.** Brokers clear the flag on live delivery, so this can't be known. | Say what the flag means. | Wording makes no claim about broker storage. | Resolved |
| E2 | **Intervals are rounded down to whole seconds**: a 1.5 s cadence shows "Avg interval 1s". | Sub-second precision. | 1.5 s shows as 1.5 s. | Resolved. `exploration_test` |
| E3 | **Live, saved and stale values look the same** in the tree. | Mark cached values and age. | Each state is visible in the row. | Resolved. Icons and age per row |
| R1 | **Dropped messages are not disclosed.** The stream discards beyond its limit silently and its count looks like a total. | Show omissions. | Stream and history say how many were dropped. | Resolved. Stream, history, topics and lag are all disclosed |
| P1 | **Deleting or forgetting leaves data behind.** Probe: the topic snapshot survives both turning off "remember values" and `ProfileStore.delete`. Broker snapshots and recordings are never offered. | Delete everything associated; say what goes. | Probe finds no files. | Resolved, after K26 and B9. `privacy_test` |
| P2 | **Android backup is left at its default**, so profiles and saved payloads may be copied to the user's cloud backup. | Disable. | Manifest opts out. | Resolved. Manifest and extraction rules; compiled in CI, not checked on a phone |

### P2

| ID | Finding | Remedy | Status |
| --- | --- | --- | --- |
| N4 | Recordings can't be reached from the workspace that made them; the recording bar has no Stop. | Link from Tools; add Stop. | Resolved |
| N5 | One-tap disconnect sits between other icons. | Move to the broker menu. | Resolved. In the menu, and asks when something is running |
| V3 | "MQTT 3.1.1" pill has more weight on the card than whether the link is encrypted. | Show security instead. | Resolved |
| V4 | Tabs, encodings and format chips run off-screen with no cue. | Menus or wrapping. | Resolved |
| V5 | White text on red, orange tags and outline-grey text miss WCAG AA in light theme. | Contrast-checked tokens. | Resolved. `theme_test` checks the contrast of both themes |
| E4 | JSON can't be folded; no path or value copy. | JSON tree. | Resolved |
| E5 | Chart opens on the first numeric field (often a constant such as `battery`) and draws through gaps. | Prefer a changing field; show gaps. | Resolved. `exploration_test` |
| E6 | No way from a topic to its stream or vice versa. | Cross links. | Resolved |
| E7 | Pause exists only for Stream; the tree shifts under the finger. | Pause for both. | Resolved; the History list needed R5 |
| C7 | Wrong credentials are retried forever after a reconnect. | Stop on authentication errors. | Resolved |
| C8 | Untrusted certificates are allowed with no lasting reminder. | Mark the connection. | Resolved. "Certificate not checked" on the card, in the switcher and at Publish |
| P3 | Payloads are visible in the app switcher. | Optional screen privacy. | Resolved in code. Native part compiled in CI, not checked on a phone |
| P4 | Exports have no redaction and no diagnostic report exists. | Redacted report and exports. | Resolved. Exports and recordings hide sensitive information by default, with a preview. It is a search by names and patterns and can miss things; the page says so. `redactor_test`, `export_test` |

### P3

| ID | Finding | Remedy | Status |
| --- | --- | --- | --- |
| V6 | Glow behind the status dot, pastel stat tiles, gradient fills. | Remove. | Resolved |
| V7 | Section headings in small caps compete with content. | Quieter headings. | Resolved |
| T1 | "Pinned", "watch list", "dashboard" and "saved", "templates", "library" are used for the same things. | One term each. | Resolved on screen: dashboard, saved messages, recordings, snapshots |
| L1 | Only the connections screen and navigation are localisable. | Extend as screens change. | Resolved. Every screen in English, Simplified Chinese and Malay. No native speaker has read them. `l10n_test`, `layout_test` |

## Navigation decision

| Option | For | Against |
| --- | --- | --- |
| Keep five tabs and the overflow menu | No change | 13 tools stay hidden; three icons still crowd the title |
| Four tabs, tools in a drawer | Largest title | Drawer is less visible than a tab; conflicts with the iOS back swipe |
| Merge Topics and Stream | Fewer tabs | They answer different questions ("what is it now" and "what just happened") |
| **Replace Stats with Tools** | Tools become visible and grouped; statistics remain one tap further | Statistics lose their own tab |

Tools was chosen. The statistics tab is looked at occasionally, while the
overflow menu held features people would otherwise not know exist.

## Found while building

| ID | Sev. | Finding | Status |
| --- | --- | --- | --- |
| B1 | P0 | The app froze at 5,000 msg/s and did not recover: both libraries re-read their whole buffer for every message. | Resolved. `flood_test`, [performance](performance.md) |
| B2 | P1 | History was limited in messages, not bytes: a few topics with pictures could end the app. | Resolved. `perf_test` |
| B3 | P1 | With a full disk, a recording claimed to go on, and Stop hung. | Resolved. `recording_test` |
| B4 | P1 | A recording cut off inside a non-ASCII character vanished from the list. | Resolved. `recording_test` |
| B5 | P1 | Table view crashed with an empty filter. | Resolved. `layout_test` opens it that way |
| B6 | P1 | The copied connection report leaked link-local IPv6 addresses. | Resolved. `privacy_test` |
| B7 | P1 | An MQTT 5 broker's refusal of a QoS 2 message was reported as success by the library. | Resolved. `delivery_integration_test` |

## Independent second review

After the work above, a separate AI reviewer used the app (the Linux build in
a virtual phone screen, with a local broker) as the six personas. It did not
get this register, the solutions or the reasoning. **It is another AI review,
not a test with people**, and it shares blind spots with the first. It rated
the app 6.5 of 10 and found two P0 problems in the new production protection.
R1 to R23 were confirmed in the code before they were fixed; R24 to R26 are
listed as reported.

| ID | Sev. | Finding | Status |
| --- | --- | --- | --- |
| R1 | P0 | "Don't ask again" on a production broker also let bulk replays and Sparkplug commands through, unlike on any other broker. | Resolved. It covers single messages only |
| R2 | P0 | That unlock was invisible and could not be taken back. | Resolved. Bar with the time left and "Ask again" |
| R3 | P1 | While the app was offline, topics were called "late" and "overdue". | Resolved, after K15 and K28. Only time spent listening counts |
| R4 | P1 | "Try the demo" needed two taps on first start. | Resolved |
| R5 | P1 | On busy topics, holding a message in History picked its neighbour. | Resolved. The list holds still while scrolled or picking |
| R6 | P1 | `host:port` was accepted and failed with a wrong explanation. | Resolved |
| R7 | P1 | "Saved … Reconnect" stayed for good, followed the user to other brokers and reconnected the wrong one. Every bar with a button had the first fault. | Resolved. A strip in its own workspace, only when needed |
| R8 | P1 | "Clear all data" lost Sparkplug metric names until the next birth message. | Resolved |
| R9 | P1 | Cleared topics were said to be deleted on the broker. | Resolved |
| R10 | P1 | Sliders and switches showed values no device had reported. | Resolved. "Unknown", or the real value |
| R11 | P1 | "Delete N retained" missed topics that had been updated live since. | Resolved. The app also says there may be more |
| R12 | P2 | The production question did not show payload, QoS or retain. | Resolved |
| R13 | P2 | A repeat ended silently with the connection. | Resolved |
| R14 | P2 | The publish sheet lost its text when closed. | Resolved |
| R15 | P2 | In kiosk mode a long touch opened the tile editor. | Resolved |
| R16 | P2 | Long topics lost their end, which tells them apart. | Resolved. The start is shortened |
| R17 | P2 | Previews began with the timestamp. | Resolved |
| R18 | P2 | A search without result was a dead end. | Resolved. Leads to the payload search |
| R19 | P2 | A corrected password still needed Retry. | Was wrongly called resolved. Resolved with H3 |
| R20 | P2 | The demo's lamp tile was set up wrong. | Resolved |
| R21 | P2 | No alert for a sensor that stops. | Resolved. "No message for … minutes" |
| R22 | P2 | A first connection without signal was not retried. | Resolved for connections that worked before |
| R23 | P3 | Labels cut at 320 dp; same names for unnamed brokers; "every 0s"; wrong names in Diagnose; bare TLS error; no error on the card; `60.000205993652344`; "1 topics". | Resolved |
| R24 | P3 | Topic counts and ages share one column without a label. | Resolved. Counts carry their unit |
| R25 | P3 | On MQTT 3.1.1 nothing hints that request/response needs MQTT 5. | Resolved. Publish says so |
| R26 | P3 | A topic cleared by someone else can come back as "(empty)" after a restart. | Resolved. Cleared values are not saved |

Regression tests are in `test/second_review_test.dart`. Replaying the steps in
the real app was done for R1 (the confirmation), R2, R3, R4, R6, R12, R17 and
the labels of R23.

**What the first review missed and why:** R1 and R2 are flaws in the first
review's own remedy, tested only for what it was meant to do. R3 and R9 to R11
are claims the app could not support, the same kind of fault as S4 and E1, in
places the first review did not look.

## Independent third review

Two separate AI reviewers looked at the finished version: one read and probed
the code (K), one used the desktop build in three languages (H). Neither got
the reasoning behind the solutions. Each worked in two steps: look for faults
without this register, then check the fixes and the older entries above. **They
are AI reviews too, not tests with people, and nothing ran on a phone.**

Everything below was reproduced or confirmed in the code before it was fixed.

### First look

| ID | Sev. | Finding | Status |
| --- | --- | --- | --- |
| K1 | P0 | A running sequence or replay went on at another broker after the address was changed. | Resolved. Everything that publishes ends with its connection |
| K2, H1 | P0 | "Check connection" logged in with the open connection's ID. The broker closed that one and sent its last will. | Resolved. Own ID, no last will |
| K3, H2 | P1 | Marking a connection as production left repeats and replies running. | Resolved; while connecting only after K21 |
| K4 | P1 | Android ends the background service after 6 hours a day, without a word. | Resolved in code: notification, notice in the app, restart when opened. **Not tried on a phone** |
| K5 | P1 | Alerts could be dead without anyone noticing. | Resolved. Reach shown on the alerts page, notice after 2 minutes without connection; needed K25 |
| K6 | P1 | The background notice said "Connected" while reconnecting. | Resolved |
| K7 | P1 | Edited subscriptions were ignored until the next connection. | Resolved |
| K8 | P1 | Restoring a backup erased passwords and protection. | Resolved |
| K9, H6 | P1 | Redaction missed many common forms. | Improved, see K27. It is a search and will always miss some |
| K10 | P2 | A connection cut off by a network change looked alive for minutes. | Partly. Noticed when the app is opened and before publishing; otherwise after up to twice the keep-alive time |
| K11 | P2 | QR codes and copied connections contained passwords in saved messages. | Resolved, after K22 |
| K12 | P2 | An imported auto-responder answered at once. | Resolved. Arrives switched off |
| K13, K14 | P2 | A changed QoS was not sent; "session taken over" was not understood from Mosquitto. | Resolved |
| K15 | P2 | Every reconnect restarted the clock of "no message for…". | Resolved for breaks under 30 s. After longer ones it restarts on purpose |
| K16 | P2 | iOS backed up saved values; lock screens showed alert text. | Resolved for files. The list of connections stays in iOS backups |
| K17, K18 | P2 | Unreadable passwords or connections were dropped silently. | Resolved, after K23 |
| K19 | P2 | Saving the history stuttered every minute. | Partly. Every 10 minutes and packed elsewhere; one large save still blocks for 0.15–0.26 s on the reviewer's machine |
| K20 | P2 | Recordings were lost from view when a connection was renamed. | Resolved |
| H3 | P1 | A corrected password did not reconnect (R19 had claimed it). | Resolved |
| H4 | P1 | "5 s ago" kept counting while the list was paused. | Resolved. Clock times while paused |
| H5, H8 | P1 | Permissions for production outlived the connection and covered retained messages. | Resolved |
| H7 | P2 | Topic and tool pages didn't name the broker. | Resolved, after H26 |
| H9–H13 | P2 | Two topic fields on button tiles; saved messages without payload; bars pushing the page down; a false "first 200 KB"; counts including restored values. | Resolved, except that the connection and "Reconnect" bars still push the page down |
| H14–H16 | P2 | Diagnosis ended without a way on; a mistyped host stayed as the name; a pasted address contradicted the form. | Resolved. Name and address follow when leaving the field, not while typing |
| H17 | P2 | At 320 dp the protection was cut off. | Resolved, after H25 |
| H18 | P2 | Errors appeared behind the sheet that caused them. | Resolved |

### Second look at the fixes

| ID | Sev. | Finding | Status |
| --- | --- | --- | --- |
| K21 | P1 | **New, caused by K10's fix:** a message of a few MB on a slow uplink was taken for a dead line, and every retry failed the same way. | Resolved. Tested against a throttled broker |
| K21b | P1 | Editing the address during a connection attempt lost production and read-only protection. | Resolved. The attempt starts again |
| K22 | P1 | Copied connections still carried passwords in dashboard tiles, properties, hex and Base64. | Resolved. The receiver is told, and asked before a message with a gap is sent |
| H19 | P1 | **MQTT 5 could not connect when the broker took more than 1 s to answer.** The library ignores the setting. | Resolved. Tested with an answer after 3 s |
| H20 | P1 | MQTT 5 told the broker a keep-alive of 0, so the broker would not notice a phone that vanished. | Resolved. Tested on the wire |
| H21 | P1 | "Pretty print" and "Minify" rounded integers beyond 19 digits, and the wrong value was sent. | Resolved |
| H22 | P1 | Diff called messages identical that differ in such a number. | Resolved |
| H23 | P1 | Raw library errors reached the user when a broker didn't answer (C2 had claimed otherwise). | Resolved for that case. An unforeseen error can still be technical |
| K23 | P2 | **New, caused by K17's fix:** with a lost Android key, no password could be saved any more. | Resolved in code: "Reset" on the connections page. **Not tried on a phone** |
| K24 | P2 | Replies paused by a short break said nothing. | Resolved |
| K25 | P2 | The "connection lost" notice was missed when the app was still open at that moment. | Resolved |
| K26 | P2 | Deleted values came back, or stayed on disk, in rare sequences. | Resolved |
| K27 | P2 | Redaction hid harmless values (camera angle, door contact, counters) and missed others. | Improved; over 20 more forms tested |
| K28 | P2 | A filter added later could raise a false "no message" alert. | Resolved |
| H24 | P2 | MQTT 5 fields were offered while MQTT 3.1.1 was still in use, and then left out silently. | Resolved |
| H25, H26 | P2 | With both flags the state was cut off; Statistics, Alerts and Map didn't name the broker. | Resolved |
| H27 | P2 | Alert pop-ups hid the reading and came back every minute. | Resolved. Reading first, at most every 10 minutes for the same value; the alert list has all |

Tests: `third_review_test`, `third_review_ui_test`,
`third_review_recheck_test` and `integration/third_review_integration_test`.

**Entries above that were wrong.** S3 ("proven per path") missed K21b. P1
("finds no files") missed K26. R3 missed K28. C2 missed H23. C3 held only in
the editor. R19 was never fixed. The common cause: a fix was tested for the
case that was reported, not for the claim that was written down.

### Last look at the newest changes

The code reviewer checked only what the second round had changed. No P0 or P1.

| ID | Sev. | Finding | Status |
| --- | --- | --- | --- |
| K29 | P2 | **New, caused by K21's fix:** after sending a lot, a dead line was noticed later and later. | Resolved. Tested |
| K30 | P2 | **New, caused by K27's fix:** hiding something in a message could turn `[true]` elsewhere in it into text. | Resolved |
| K31 | P2 | **New, caused by H27's fix:** a second, separate event within 10 minutes did not pop up. | Resolved. Only a condition that simply goes on stays quiet |
| K32 | P2 | Subscriptions edited while connecting were ignored. | Resolved |
| K33 | P2 | Copied connections kept secrets inside topics of tiles and replies. | Resolved. Every topic is searched |
| K34 | P2 | A value cleared by another client could return if the app was killed within 10 minutes. | Resolved |
| K35 | P3 | An overlapping filter restarted the silence clock; large integers failed payload checks; a deliberate disconnect was logged as an interruption; a gap in a topic did not ask; a few harmless values were hidden. | Resolved |
| B8 | P2 | Found while testing these: an app that was busy or paused for a moment could take a live connection for dead. | Resolved |
| B9 | P2 | Found while testing these: a file with saved values could stay behind when "Remember last values" was switched off during a save. | Resolved. Saves and deletions run one after the other |


## Cycle of 26 December: made for work on site

No large features. The aim: an engineer in front of a machine takes out the
phone although the laptop is in the bag. What was open before, and what became
of it:

| Open before | Now |
| --- | --- |
| Handing over 8 MB blocked the app for 0.5 to 1.3 s | 3 to 13 ms ([measured](performance.md)) |
| Saving, snapshots and large exports blocked the screen | In a second thread or in slices |
| Reconnecting up to 5 minutes apart | At most 10 s while the app is open, at once when the network returns |
| Bars pushed the page down | They stand at the bottom; nothing above moves |
| Redaction missed plates, host names, names in sentences | Covers the usual forms of all three. It can still miss things, and says so |
| Outlined fields everywhere, crowded Publish, long JSON previews | Filled fields, one send bar, field names and values as text |
| Tools was a long list | Four groups by what one wants to do |
| Words a beginner doesn't know | "MQTT in eleven words", linked where the words occur |
| One density | Comfortable or compact rows; optional stronger contrast |

Two independent AI reviewers then looked at it, one with the running app on a
simulated plant with hidden faults, one at the code. Neither had seen the
author's opinion. Their scores, unchanged, **given before the fixes below**:

| Hands-on, on a phone-sized screen | Score |
| --- | --- |
| Professional debugging | 7.5 |
| Look | 8.5 |
| Use and navigation | 8 |
| For beginners | 8.5 |
| Publishing safeguards | 9.5 |
| **Overall** | **8.2** |

> For reading and safe commands on the floor I would already reach for it; for
> root-cause work over more than a few minutes, still the laptop.

Code: publishing 8, connection 8, large data 8, localisation 8, redaction 6,
durability 6. Its 14 findings, none of them P1, are fixed and tested. Two
mattered: closing the app while saved values were still loading could shorten
them, and "Clear" during loading let them come back.

What sent the hands-on reviewer to the laptop, and what was done:

| Finding | Status |
| --- | --- |
| Which machine is wrong had to be searched for, topic by topic | Topics that fell silent, send broken JSON or fail a check are listed with the time it began, and marked on closed branches |
| "All quiet" was shown while a topic was late but not yet overdue | Says how many are later than usual |
| 200 messages are three minutes at one a second | 1,000 by default, up to 10,000. Chart and Compare say when older values are gone |
| When did this value change? | History shows only changes, or the changes of one field; wrong messages are marked |
| Stream search took one word, and only in topics | Several words, in topic, name or payload |
| A page called "state" | Two levels in the title, the full topic below |
| In landscape the search had no room, and there were two pause buttons | Fixed |
| After publishing, one had to go looking for the answer | One tap shows what comes back; the button never moves |
| Names in "Driver …", in `operator`, in badge topics, and before the message that gave them away | Hidden, wherever a name was learned |
| Clipped last time in charts, dark tooltip colours, times without a zone, closed small trees | Fixed |

Nobody independent has seen these last fixes. While checking them the author
found one mistake of their own: three quick messages and then silence, as from
a button, raised a lasting warning. It now takes a steady rhythm.

## Ratings

The first column is the author's judgement before the overhaul. All others are
from independent AI reviewers. The author's own "after" ratings (mostly 8) are
gone from this table: the third review showed they were too high.

| Area | Before | Second review | Third, first look | Third, after fixes | What holds it back |
| --- | --- | --- | --- | --- | --- |
| First use | 4 | 6 | 7 | 7 | MQTT words a beginner doesn't know |
| Finding things | 6 | 6 | 7 | 7 | Tools is a long list |
| Topic exploration | 6 | 7 | 8 | 7 | H21, H22 (fixed since) |
| Publishing safety | 3 | 5 | 6 | 8 | H21, placeholders (fixed since) |
| Honest status | 3 | 7 | 6 | 7 | H22 (fixed since) |
| Error recovery | 5 | 6 | 6 | 6 | H19, H23 (fixed since) |
| Visual quality | 5 | 8 | 7 | 7 | Long forms are cramped |
| Small screens | 4 | 7 | 5 | 6 | H25 (fixed since) |
| Large data | 2 | – | 8 | 8 | |
| Privacy of exports | – | – | 7 | 8 | Free text |
| Chinese / Malay | – | – | 7 / 6 | 8 / 7 | No native speaker yet |
| **Overall, hands-on** | – | 6.5 | 6.5 | **7** | The later cycle (above): 8.2 |

"Fixed since" means that nobody independent has used the app after that fix.

The code reviewer's scores. The last column was given before K29 to K35, B8 and
B9 were fixed.

| Area | First look | After fixes | Last look | What holds it back |
| --- | --- | --- | --- | --- |
| Publishing safeguards | 5 | 7 | 8 | |
| Connection robustness | 6 | 6 | 7 | K29, K32; no mobile network tried |
| Credentials | 5 | 6 | 7 | K33; Android key loss not tried |
| Redaction | 4 | 6 | 6 | A search can't find everything; K30 |
| Background, notifications | 3 | 6 | 7 | Unproven on a phone |
| Large data, memory | 7 | 7 | 7 | |
| Data durability | 5 | 6 | 7 | K34 |
| Localisation mechanics | 7 | 7 | 7 | |

**Read these numbers with care.** In every round, fixes brought new faults (K21,
K23, K29 to K31). The last fixes have tests, but no independent review, and some
faults only show on a real phone.

## Still open

1. **No phone has run this version.** Touch, keyboard, background behaviour,
   notifications, secure storage, app-switcher cover, battery and speed are
   unchecked. [The checklist](device-acceptance.md) says what to try.
2. **No person has tried it.** Five short sessions (two beginners, two daily
   MQTT users, one plant engineer) would show what no AI review can.
3. **No native speaker has read the Chinese and Malay texts.**

P1: none known in the code. Points 1 to 3 are the gaps that matter.

P2:

- Redaction is a search for patterns. It will miss some names, nicknames and
  addresses. The preview and the warning are the safeguard.
- Attention marks look at the latest messages while the workspace is open. They
  don't replace alerts, and a device that sends irregularly is never called
  silent.
- History beyond the limit is gone unless it was recorded.
- iPhone backups include the list of connections and saved messages, without
  the connections' passwords.
- After a break of more than 30 seconds, "no message for…" starts counting
  again.
- Receiving a single 8 MB message takes about 0.1 s without a break.

P3:

- After changing the language, messages already shown keep the old one.
