#!/usr/bin/env python3
"""Publishes synthetic traffic at a fixed rate (needs paho-mqtt 2).

  publish.py PORT RATE SECONDS [--topics N] [--size BYTES] [--levels N]
             [--retain]
"""
import argparse
import json
import random
import time

import paho.mqtt.client as mqtt

a = argparse.ArgumentParser()
a.add_argument("port", type=int)
a.add_argument("rate", type=int, help="messages per second, 0: as fast as possible")
a.add_argument("seconds", type=float)
a.add_argument("--topics", type=int, default=500)
a.add_argument("--size", type=int, default=60)
a.add_argument("--levels", type=int, default=5)
a.add_argument("--retain", action="store_true")
a.add_argument("--once", action="store_true", help="each topic once, then stop")
o = a.parse_args()

c = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
c.max_queued_messages_set(0)
c.connect("127.0.0.1", o.port)
c.loop_start()
middle = "/".join(f"level{i}" for i in range(max(0, o.levels - 4)))
names = [
    "/".join(x for x in ("load", f"site{i % 10}", f"hall{i // 10 % 40}", middle, f"device{i}") if x)
    for i in range(o.topics)
]
pad = "x" * max(0, o.size - 45)
start = time.time()
sent = 0
while True:
    elapsed = time.time() - start
    if elapsed >= o.seconds and not o.once:
        break
    due = int(elapsed * o.rate) if o.rate else sent + 1000
    for _ in range(due - sent):
        if o.once and sent >= o.topics:
            break
        c.publish(
            names[sent % o.topics],
            json.dumps({"value": round(random.random() * 100, 3), "seq": sent, "pad": pad}),
            retain=o.retain,
        )
        sent += 1
    if o.once and sent >= o.topics:
        break
    time.sleep(0.005)
took = time.time() - start
while c.want_write() or len(c._out_packet):
    time.sleep(0.05)
time.sleep(0.5)
c.disconnect()
c.loop_stop()
print(f"sent={sent} seconds={took:.1f} rate={sent / took:.0f}/s")
