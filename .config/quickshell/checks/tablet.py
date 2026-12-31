#!/usr/bin/env python3
"""python3 checks/tablet.py — reading a tablet out of /proc and its buttons."""
import os, sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "services"))
import tablet as T

# BTN_TOOL_PEN is bit 320 (word 5), BTN_0..BTN_3 bits 256-259 (word 4).
PROC = '''I: Bus=0003 Vendor=056a Product=0374 Version=0110
N: Name="Wacom Intuos S Pen"
H: Handlers=mouse3 event17
B: EV=1b
B: KEY=1c03 0 0 0 0 0

I: Bus=0003 Vendor=056a Product=0374 Version=0110
N: Name="Wacom Intuos S Pad"
H: Handlers=event18 js0
B: KEY=f 0 0 0 0

I: Bus=0003 Vendor=046d Product=0001 Version=0110
N: Name="A keyboard"
H: Handlers=event3
B: KEY=1000000000007 ff
'''
pen, pad = T.nodes(PROC)
assert (pen["kind"], pen["node"], pad["kind"], pad["node"]) == ("pen", "/dev/input/event17", "pad", "/dev/input/event18")
assert pad["keys"] == {256, 257, 258, 259}
if os.path.isdir("/usr/share/libwacom"):
    assert T.describe("056a:0374") == ("Wacom Intuos S", [256, 257, 258, 259])

data = b"".join(T.EVENT.pack(0, 0, *e) for e in [(1, 256, 1), (0, 0, 0), (1, 257, 1), (1, 256, 0), (1, 256, 2)])
out = list(T.commands(data, {"256": ["CTRL", "z"]}))
assert [l.split("state = ")[1][:4] for l in out] == ['"dow', '"up"'], out
try:
    T.command(['"', "z"], True)
    raise SystemExit("accepted a quote")
except AssertionError:
    pass
assert T.info() is None or T.info()["width"] > 0
print("ok")
