# Performance measurements

Measured on 25 December 2026 on a 4-core x86-64 Linux VM without a graphics
card, with Mosquitto on the same machine. These are **not phone numbers**: a
phone has a slower processor but a real GPU. They show how the app scales and
that nothing grows without limit. Measure on your own devices before relying
on a figure.

How: `tool/load/main_load.dart` is the real app in a release build with a
connection opened automatically; `tool/load/publish.py` sends the traffic.
Once a second it prints what arrived, the longest time the UI thread was busy
without a break ("stall"), and memory. A stall below about 100 ms is not felt
as freezing.

| Load | Received | Longest stall | Memory at the end |
| --- | --- | --- | --- |
| App idle, connected | | 20 ms | 322–333 MB¹ |
| 100 msg/s, 500 topics | all | 41 ms | 346 MB |
| 1,000 msg/s, 500 topics | all | 55 ms | 380 MB |
| 5,000 msg/s, 10,000 topics, tree expanded³ | all 34,983 | 61 ms | 387 MB |
| 5,000 msg/s into 50,000 topics, 12 levels deep | all 49,980 | 75 ms | 410 MB |
| 5,000 msg/s, Stream tab, MQTT 5 | all 24,986 | 65 ms | 364 MB |
| 50,000 retained messages on connect | all, in 2 s | 75 ms | 402 MB |
| Two brokers connected, 2,500 msg/s on one² | all | 77 ms | 362 MB |
| 25 payloads of 1 MB per second, 8 s | all 199 | 107 ms | 615 MB, level since second 5 |

¹ Including the software renderer, which a phone doesn't need.
² Measured before the change below; it does not concern this load.
³ Repeated with the final version of this branch; the others are from shortly
before, when list rows were simpler.

Frame times are left out: this machine draws in software (40–70 ms a frame),
which says nothing about a phone. Building a frame took 0.3–3 ms (median per
second, 12.6 ms while 10,000 rows appeared).

Preparing a redacted export of 50,000 messages (12 MB) took about 6 s in debug
mode, in a second thread, so the app stays usable meanwhile.

## What the measurements changed

**The app froze at 5,000 msg/s.** Both MQTT libraries keep received bytes in
one list and re-read and move it for every message. When traffic arrived
faster than that, the backlog slowed it further. With MQTT 5 the app did not
respond for 30.6 s after 3 s of traffic; the app under full load never
recovered while it was watched. Now the app cuts the input into packets itself
and works in slices of at most 8 ms:

| Transport alone, debug mode, 3 s of traffic | Before | After |
| --- | --- | --- |
| MQTT 5, 5,000 msg/s | 30,574 ms | 48 ms |
| MQTT 3.1.1, about 34,000 msg/s | 13,860 ms⁴ | 72 ms |
| MQTT 5, about 31,000 msg/s | 16,565 ms⁴ | 69 ms |

⁴ With the first version of the fix, without slices.

`test/flood_test.dart` keeps this from coming back: 40,000 messages in one go
through the real libraries, on every test run.

**History had no limit in bytes**, only 200 messages per topic. 50 kept
camera pictures on a few topics would have been enough to end the app.

**Large messages blocked the app.** Handing over 8 MB went through a text
copy of every byte. Saved values and snapshots were packed and unpacked on the
UI thread. Now large payloads go to the network as they are, and files are
handled in a second thread or in slices. Longest block of the UI thread in a
test build:

| | Before | After |
| --- | --- | --- |
| Publish 8 MB, MQTT 3.1.1 (TCP / WebSocket / TLS) | 765 / 879 / 771 ms | 13 / 10 / 4 ms |
| Publish 8 MB, MQTT 5 (TCP / WebSocket / TLS) | 279 / 327 / 188 ms | 8 / 9 / 3 ms |
| Fill the tree with 100,000 saved values | 1,436 ms | 15 ms |
| Read saved values | 342 ms | 14 ms |
| Write saved values | 83 ms | 21 ms |
| Save a snapshot | 47 ms | 9 ms |
| List snapshots | 42 ms | 5 ms |

Receiving a single 8 MB message still takes about 0.1 s without a break.

A redacted export takes about 0.18 ms per small message in a test build,
including a first pass that learns names and writing the file. It was about
0.1 ms before it knew number plates, host names and names in sentences. It runs
in a second thread.

**A longer history and the search for faults.** Topic pages were measured in a
test build with 200, 1,000 and 10,000 kept messages: opening History took 115,
50 and 46 ms (the first includes warming up), filtering 10,000 messages for
changes 62 ms, and a new message 23 to 41 ms with 10,000. The release build
with 5,000 msg/s into 10,000 topics, tree expanded, for 32 s: longest stall
96 ms, typically 25 ms, memory 471 MB. The search for silent or broken topics
uses at most about 6 ms a second; on 10,000 topics it needs a while to get
round.

## Limits

| What | Limit | What the app does and says |
| --- | --- | --- |
| Messages per topic | 1,000 (Settings: 20 to 10,000) | History tab says how many are gone |
| All histories of a connection | 96 MB | Drops old messages of the biggest topics; every topic keeps its latest value; Statistics shows use and says when it happened |
| Stream | 5,000 messages (Settings) or 64 MB | Says how many left the stream |
| Topics in the tree | 200,000 | Says so above the tree; messages remain in the stream |
| Received but not processed | 64 MB | Notice from 256 KB on; above the limit the connection is closed with the reason |

To keep everything, record to a file.

## Half an hour at 1,000 messages a second

1.8 million messages on 2,000 topics, desktop release build, other work running
on the same machine. Memory of the whole process:

| Minute | 0 | 2 | 4 | 10 | 20 | 30 |
| --- | --- | --- | --- | --- | --- | --- |
| MB | 345 | 438 | 532 | 526 | 526 | 520 |

It rises while the histories fill up to their limit, then stays between 510 and
570 MB. The connection held. It used about 65 % of
one processor core, which on a phone means warmth and a short battery life:
subscribe to what you need, or pause.

## Not measured

- Real phones and tablets, and mobile networks.
- Sessions longer than half an hour (see above), and every kind of battery
  use.
- Android and iOS stopping the app in the background.
