# MqttEye product and UX review

This register was written **before** the overhaul on `claude/product-overhaul`
(base commit `d69255b`). The *Status* column is updated as work lands; see the
end of the file for what is still open.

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
| S1 | **Repeat publishes half-typed edits.** The repeat timer re-reads the form on each tick. Probe: repeating to `plant/line3/set` while retyping the topic sent a message to `plant`. | Freeze the message when repeat starts. | Editing during repeat never changes what is sent; test covers it. | Open |
| S2 | **The destination broker can be unreadable.** On a 320 dp phone the title is `H…`; at 412 dp a normal name is cut after 14 characters (`before/small_light_publish.png`). | Slim app bar; name the broker and topic at the publish button. | Broker name readable at 320 dp and beside Publish. | Open |
| S3 | **No protection for production brokers.** One tap on a tile, saved message or retained delete reaches a live plant. | Read-only profiles enforced in the service layer; optional production flag that asks first. | Every publish path is refused for read-only, proven per path. | Open |

### P1

| ID | Finding and evidence | Remedy | Accepted when | Status |
| --- | --- | --- | --- | --- |
| S4 | **"Published" is claimed without evidence** at all QoS levels (`before/publish-sent.png`). | Track PUBACK/PUBREC/PUBCOMP per message. | QoS 0 never implies acknowledgement; rejected, timed out and unknown are distinct. | Open |
| S5 | **Automated publishing is invisible and has no single stop.** Repeat, sequence, responders and replay each hide on their own screen. | Persistent banner with Stop. | One tap stops everything from any tab. | Open |
| S6 | **Saved message "Send now" sends placeholders literally** (`{{timestamp}}`), unlike the form. | Expand in both. | Same bytes from both paths. | Open |
| S7 | **Publishing an empty retained message deletes the retained value with no warning** from the form, tiles and templates. | Confirm. | Form asks before a retained empty publish. | Open |
| C1 | **Duplicate client IDs fight forever.** Probe: two clients swapped the connection every second; the log only says "Connection lost". | Detect repeated short-lived connections, explain, slow down. | Banner names the likely cause and offers a new ID. | Open |
| C2 | **MQTT 5 drop shows `LateInitializationError: Field 'disconnectMessage'…`** to the user (probe). | Guard the library access. | No Dart error text in the UI. | Open |
| C3 | **Failed secret storage is silent.** The password works until restart, then vanishes. | Tell the user. | Save reports the failure. | Open |
| C4 | **No way in without a broker**, and public broker chips are added on tap with no notice that anyone can read them. | Offline demo; consent dialog. | Demo opens no socket; public brokers need an explicit yes. | Open |
| C5 | **The editor shows everything at once** and rejects a pasted URL. Leaving discards edits without asking. | Basic fields first; parse URLs; guard unsaved changes. | First connection needs only a host; pasted URL fills the form. | Open |
| C6 | **Subscription refusals are easy to miss**: only in the log and subscriptions screen, while Topics says "Waiting for messages…". | Say it where the user waits. | Refused filters shown on Topics. | Open |
| N1 | **13 tools in a flat overflow menu** (`before/session-menu.png`). | A Tools destination, grouped by task. | Every tool reachable in two taps and labelled. | Open |
| N2 | **Leaving a workspace loses the draft, filters, tab and selection.** | Keep view state with the session. | Return to the same tab, draft and filters. | Open |
| N3 | **No broker switcher.** | Tap the title. | Switch in two taps, state intact. | Open |
| V1 | **Layouts break with large text**: 14 overflows at 200 %, 7 at 320 dp. | Flexible layouts. | Matrix test reports none. | Open |
| V2 | **Update flash covers the tree**, hiding which value changed. | Mark only the row that received a message, and quietly. | Parents don't flash; reduced-motion respected. | Open |
| E1 | **"Retained: No" is stated for live updates of a retained topic.** Brokers clear the flag on live delivery, so this can't be known. | Say what the flag means. | Wording makes no claim about broker storage. | Open |
| E2 | **Intervals are rounded down to whole seconds**: a 1.5 s cadence shows "Avg interval 1s". | Sub-second precision. | 1.5 s shows as 1.5 s. | Open |
| E3 | **Live, saved and stale values look the same** in the tree. | Mark cached values and age. | Each state is visible in the row. | Open |
| R1 | **Dropped messages are not disclosed.** The stream discards beyond its limit silently and its count looks like a total. | Show omissions. | Stream and history say how many were dropped. | Open |
| P1 | **Deleting or forgetting leaves data behind.** Probe: the topic snapshot survives both turning off "remember values" and `ProfileStore.delete`. Broker snapshots and recordings are never offered. | Delete everything associated; say what goes. | Probe finds no files. | Open |
| P2 | **Android backup is left at its default**, so profiles and saved payloads may be copied to the user's cloud backup. | Disable. | Manifest opts out. | Open |

### P2

| ID | Finding | Remedy | Status |
| --- | --- | --- | --- |
| N4 | Recordings can't be reached from the workspace that made them; the recording bar has no Stop. | Link from Tools; add Stop. | Open |
| N5 | One-tap disconnect sits between other icons. | Move to the broker menu. | Open |
| V3 | "MQTT 3.1.1" pill has more weight on the card than whether the link is encrypted. | Show security instead. | Open |
| V4 | Tabs, encodings and format chips run off-screen with no cue. | Menus or wrapping. | Open |
| V5 | White text on red, orange tags and outline-grey text miss WCAG AA in light theme. | Contrast-checked tokens. | Open |
| E4 | JSON can't be folded; no path or value copy. | JSON tree. | Open |
| E5 | Chart opens on the first numeric field (often a constant such as `battery`) and draws through gaps. | Prefer a changing field; show gaps. | Open |
| E6 | No way from a topic to its stream or vice versa. | Cross links. | Open |
| E7 | Pause exists only for Stream; the tree shifts under the finger. | Pause for both. | Open |
| C7 | Wrong credentials are retried forever after a reconnect. | Stop on authentication errors. | Open |
| C8 | Untrusted certificates are allowed with no lasting reminder. | Mark the connection. | Open |
| P3 | Payloads are visible in the app switcher. | Optional screen privacy. | Open |
| P4 | Exports have no redaction and no diagnostic report exists. | Redacted report. | Open |

### P3

| ID | Finding | Remedy | Status |
| --- | --- | --- | --- |
| V6 | Glow behind the status dot, pastel stat tiles, gradient fills. | Remove. | Open |
| V7 | Section headings in small caps compete with content. | Quieter headings. | Open |
| T1 | "Pinned", "watch list", "dashboard" and "saved", "templates", "library" are used for the same things. | One term each. | Open |
| L1 | Only the connections screen and navigation are localisable. | Extend as screens change. | Open |

## Navigation decision

| Option | For | Against |
| --- | --- | --- |
| Keep five tabs and the overflow menu | No change | 13 tools stay hidden; three icons still crowd the title |
| Four tabs, tools in a drawer | Largest title | Drawer is less visible than a tab; conflicts with the iOS back swipe |
| Merge Topics and Stream | Fewer tabs | They answer different questions ("what is it now" and "what just happened") |
| **Replace Stats with Tools** | Tools become visible and grouped; statistics remain one tap further | Statistics lose their own tab |

Tools was chosen. The statistics tab is looked at occasionally, while the
overflow menu held features people would otherwise not know exist.
