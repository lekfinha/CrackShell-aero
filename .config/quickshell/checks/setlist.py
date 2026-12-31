#!/usr/bin/env python3
"""The parts of setlist.py and transcript.py that decide something."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../services/scripts"))
sys.dont_write_bytecode = True
import setlist as s, transcript as t

assert s.setlist_id("https://www.setlist.fm/setlist/arca/2026/maravilla-37a35bf.html?tour=x") == "37a35bf"
assert s.setlist_id("13D6A3C5") == "13d6a3c5" and s.setlist_id("https://www.setlist.fm/") == ""
show = {"artist": {"name": "A"}, "sets": {"set": [{"song": [{"name": "Intro", "tape": True}, {"name": "One > Two"}]},
        {"encore": 1, "song": [{"name": "Tres", "cover": {"name": "B"}}, {"name": ""}]}]}}
assert [(x["title"], x["cover"]) for x in s.songs_of(show)] == [("One", ""), ("Two", ""), ("Tres", "B")]
assert s.normalize("D\u00e9j\u00e0 Vu, Ma\u00f1ana!") == "deja vu manana" and s.normalize("\u6b8b\u9177") != ""
good = s.score("Master of Puppets (Remastered)", "Metallica", "Master of Puppets", "Metallica")
assert good > 0.95
assert s.score("Fuel", "Metallica", "Hardwired", "Metallica") == 0
assert s.score("One (Karaoke Version)", "Party Tyme", "One", "Metallica") < 0.5
assert s.score("One (Live)", "Metallica", "One", "Metallica") < s.score("One", "Metallica", "One", "Metallica")
assert s.score("Under Cover", "X", "Under Cover", "X") == 1

for url in ("https://www.youtube.com/watch?v=jNQXAC9IVRw&t=3", "https://youtu.be/jNQXAC9IVRw?si=a", "https://www.youtube.com/shorts/jNQXAC9IVRw", "jNQXAC9IVRw",
            "https://www.youtube.com/watch?list=PL123&v=jNQXAC9IVRw"):
    assert t.video_id(url) == "jNQXAC9IVRw", url
assert t.video_id("https://www.youtube.com/@canal") == ""
assert t.file_name("\u00bfQu\u00e9? a/b: c") == "\u00bfQu\u00e9_ a_b_ c" and t.file_name("../..") == "_" and len(t.file_name("\u00e1" * 300).encode()) <= 200
assert t.paragraphs([("a" * 250, 0, 1), ("b", 1, 1), ("c", 9, 1)]) == ["a" * 250 + " b", "c"] and t.paragraphs([]) == []
print("ok")
