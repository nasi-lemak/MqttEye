# MqttEye product and UX review

The first register was written **before** the overhaul on
`claude/product-overhaul` (base commit `d69255b`). Defects found while
building follow (B), then the findings of a separate reviewer (R) and what is
still open. File names in the *Status* column are tests.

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
| S3 | **No protection for production brokers.** One tap on a tile, saved message or retained delete reaches a live plant. | Read-only profiles enforced in the service layer; optional production flag that asks first. | Every publish path is refused for read-only, proven per path. | Resolved, after the second review found gaps (R1, R2, R12). Tested per path |

### P1

| ID | Finding and evidence | Remedy | Accepted when | Status |
| --- | --- | --- | --- | --- |
| S4 | **"Published" is claimed without evidence** at all QoS levels (`before/publish-sent.png`). | Track PUBACK/PUBREC/PUBCOMP per message. | QoS 0 never implies acknowledgement; rejected, timed out and unknown are distinct. | Resolved. `delivery_integration_test` against Mosquitto, both versions |
| S5 | **Automated publishing is invisible and has no single stop.** Repeat, sequence, responders and replay each hide on their own screen. | Persistent banner with Stop. | One tap stops everything from any tab. | Resolved. One bar, one Stop; `publish_safety_test` |
| S6 | **Saved message "Send now" sends placeholders literally** (`{{timestamp}}`), unlike the form. | Expand in both. | Same bytes from both paths. | Resolved. Form and saved messages use one function, `buildPublish` |
| S7 | **Publishing an empty retained message deletes the retained value with no warning** from the form, tiles and templates. | Confirm. | Form asks before a retained empty publish. | Resolved. Form, saved messages and tiles ask |
| C1 | **Duplicate client IDs fight forever.** Probe: two clients swapped the connection every second; the log only says "Connection lost". | Detect repeated short-lived connections, explain, slow down. | Banner names the likely cause and offers a new ID. | Resolved. Unit and integration tests with two clients |
| C2 | **MQTT 5 drop shows `LateInitializationError: Field 'disconnectMessage'…`** to the user (probe). | Guard the library access. | No Dart error text in the UI. | Resolved. Library errors are never shown |
| C3 | **Failed secret storage is silent.** The password works until restart, then vanishes. | Tell the user. | Save reports the failure. | Resolved. `workspace_test` with a store that refuses |
| C4 | **No way in without a broker**, and public broker chips are added on tap with no notice that anyone can read them. | Offline demo; consent dialog. | Demo opens no socket; public brokers need an explicit yes. | Resolved. Demo test opens no socket; the one-tap start needed R4 |
| C5 | **The editor shows everything at once** and rejects a pasted URL. Leaving discards edits without asking. | Basic fields first; parse URLs; guard unsaved changes. | First connection needs only a host; pasted URL fills the form. | Resolved, after R6 (`host:port`) |
| C6 | **Subscription refusals are easy to miss**: only in the log and subscriptions screen, while Topics says "Waiting for messages…". | Say it where the user waits. | Refused filters shown on Topics. | Resolved. Strip on Topics with Review |
| N1 | **13 tools in a flat overflow menu** (`before/session-menu.png`). | A Tools destination, grouped by task. | Every tool reachable in two taps and labelled. | Resolved. Tools tab |
| N2 | **Leaving a workspace loses the draft, filters, tab and selection.** | Keep view state with the session. | Return to the same tab, draft and filters. | Resolved. `workspace_test`; sheets needed R14 |
| N3 | **No broker switcher.** | Tap the title. | Switch in two taps, state intact. | Resolved. `workspace_test` |
| V1 | **Layouts break with large text**: 14 overflows at 200 %, 7 at 320 dp. | Flexible layouts. | Matrix test reports none. | Resolved. `layout_test`: 33 screens, five sizes, 166 checks, 0 failures |
| V2 | **Update flash covers the tree**, hiding which value changed. | Mark only the row that received a message, and quietly. | Parents don't flash; reduced-motion respected. | Resolved. Only the row itself, 0.6 s, off with reduced motion |
| E1 | **"Retained: No" is stated for live updates of a retained topic.** Brokers clear the flag on live delivery, so this can't be known. | Say what the flag means. | Wording makes no claim about broker storage. | Resolved |
| E2 | **Intervals are rounded down to whole seconds**: a 1.5 s cadence shows "Avg interval 1s". | Sub-second precision. | 1.5 s shows as 1.5 s. | Resolved. `exploration_test` |
| E3 | **Live, saved and stale values look the same** in the tree. | Mark cached values and age. | Each state is visible in the row. | Resolved. Icons and age per row |
| R1 | **Dropped messages are not disclosed.** The stream discards beyond its limit silently and its count looks like a total. | Show omissions. | Stream and history say how many were dropped. | Resolved. Stream, history, topics and lag are all disclosed |
| P1 | **Deleting or forgetting leaves data behind.** Probe: the topic snapshot survives both turning off "remember values" and `ProfileStore.delete`. Broker snapshots and recordings are never offered. | Delete everything associated; say what goes. | Probe finds no files. | Resolved. `privacy_test` |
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
| R3 | P1 | While the app was offline, topics were called "late" and "overdue". | Resolved. Only time spent listening counts |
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
| R19 | P2 | A corrected password still needed Retry. | Claimed as resolved, but it was not: see H3 |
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

## Ratings

Before and after are the author's judgement. The reviewer's column is
independent, but from **before** R1 to R23 were fixed. Nobody has rated the
result since.

| Area | Before | Reviewer | After | Why |
| --- | --- | --- | --- | --- |
| First use | 4 | 6 | 8 | One field to connect, a demo without a broker |
| Finding things | 6 | 6 | 8 | Joined levels, topic ends visible, way to payloads; no search in both at once |
| Topic exploration | 6 | 7 | 8 | Folding, changes marked, stable lists |
| Publishing safety | 3 | 5 | 8 | Read-only and production enforced and visible. Not 9: the first version had two holes |
| Honest claims | 3 | 7 | 8 | Delivery, retained, silence and omissions |
| Error recovery | 5 | 6 | 8 | Reasons with a next step, notices when something ends |
| Visual quality | 5 | 8 | 8 | One quiet theme, contrast checked |
| Small and large screens | 4 | 7 | 8 | Checked in five sizes; not on devices |
| High traffic | 2 | – | 7 | Froze before. Measured on a desktop only |
| Languages | 3 | – | 3 | Unchanged |

## Still open

1. **No phone has run this version.** Touch, keyboard, background behaviour,
   notifications, app-switcher cover, battery and speed are unchecked.
2. **No person has tried it.** Five short sessions (two beginners, two daily
   MQTT users, one plant engineer) would show what no AI review can.
3. Most screens are English only (L1).
4. Message exports and recordings can't be redacted (P4).
5. R24, R25, R26.
