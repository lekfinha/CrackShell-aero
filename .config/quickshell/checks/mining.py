#!/usr/bin/env python3
"""python3 checks/mining.py — the mine only ever clicks on the game."""
import os, sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "services", "scripts"))
import mining as M


def win(name, x, y, w, h, space=1, **more):
    return {"address": name, "at": [x, y], "size": [w, h], "workspace": {"id": space}, "mapped": True, "hidden": False,
            "floating": False, "pinned": False, "fullscreen": 0, "focusHistoryID": 5, **more}


mon = [{"x": 0, "y": 0, "width": 1920, "height": 1080, "scale": 1, "activeWorkspace": {"id": 1}, "specialWorkspace": {"id": 0}},
       {"x": 1920, "y": 0, "width": 2560, "height": 1080, "scale": 1, "activeWorkspace": {"id": 2}, "specialWorkspace": {"id": 0}}]
game = win("game", 0, 40, 1920, 1000)
top = lambda clients, x=500, y=500, m=mon: (M.on_top(clients, m, x, y) or {}).get("address")

assert top([game]) == "game"
assert top([game], 500, 20) is None, "above the window"
assert top([win("game", 0, 40, 1920, 1000, 3)]) is None, "in a workspace out of view"
assert top([win("game", 2500, 40, 1000, 1000)], 2600) is None, "scrolled over the other monitor"
assert top([win("game", 2500, 40, 1000, 1000, 2)], 2600) == "game", "on the second monitor"
assert top([game, win("notes", 400, 400, 300, 300, floating=True)]) == "notes", "floating over it"
assert top([game, win("notes", 400, 400, 300, 300, floating=True)], 100) == "game", "floating elsewhere"
assert top([game, win("film", 0, 0, 1920, 1080, fullscreen=2)]) == "film", "something fullscreen"
over = [dict(mon[0], specialWorkspace={"id": -98}), mon[1]]
assert top([game, win("term", 200, 200, 900, 700, -98)], m=over) == "term", "special workspace"
assert top([game], m=over) is None, "special workspace open next to it"

moved = win("game", 100, 40, 1920, 1000)
for _ in range(200):
    x, y = M.spot(moved, (300, 400, 50, 60), (300, 360))
    assert 400 <= x < 450 and 400 <= y < 460, "the area follows the window"
print("mining ok")
