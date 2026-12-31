#!/usr/bin/env python3
"""What services/scripts/feeds.py makes of feeds and subscription lists."""
import os, sys, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../services/scripts"))
sys.dont_write_bytecode = True
import feeds as f

title, items = f.parse(b'''<feed xmlns="http://www.w3.org/2005/Atom" xmlns:media="http://search.yahoo.com/mrss/"><title>Canal</title>
<entry><title>Uno &amp;amp; dos</title><link rel="alternate" href="https://www.youtube.com/watch?v=a"/><published>2026-12-25T14:00:00+00:00</published>
<media:group><media:thumbnail url="https://i1.ytimg.com/vi/a/hqdefault.jpg"/></media:group></entry>
<entry><title>malo</title><link href="javascript:alert(1)"/></entry></feed>''')
assert title == "Canal" and len(items) == 1, items
assert items[0] == {"link": "https://www.youtube.com/watch?v=a", "title": "Uno & dos",
                    "image": "https://i1.ytimg.com/vi/a/mqdefault.jpg", "date": 1798207200000}, items

_, items = f.parse(b'''<rss><channel><title>Diario</title><item><title>&lt;b&gt;Hola&lt;/b&gt;</title><link>/nota</link>
<pubDate>Fri, 25 Dec 2026 11:00:00 -0300</pubDate><description>&lt;img src="https://x.cl/a.jpg"&gt;</description></item></channel></rss>''', "https://x.cl/rss")
assert items == [{"link": "https://x.cl/nota", "title": "Hola", "image": "https://x.cl/a.jpg", "date": 1798207200000}], items

for bad in (b"<html/>", b"nada", b"<rss/>"):
    try:
        f.parse(bad)
    except ValueError:
        continue
    raise AssertionError(bad)

item = lambda link, date: {"link": link, "date": date}
first = f.merge(None, [item("a", 5), item("b", 0)], 100)
assert [i["found"] for i in first] == [5, 0]
later = f.merge(first, [item("a", 5), item("c", 7)], 200)
assert {i["link"]: i["found"] for i in later} == {"a": 5, "c": 200}

for text in ("ID del canal,URL del canal,T\u00edtulo\nUC7-YMmnc0ppcWmio8t1WdcA,http://x,\"Uno, dos\"\n",
             '<?xml version="1.0"?><opml><body><outline text="g"><outline title="Uno, dos" xmlUrl="%sUC7-YMmnc0ppcWmio8t1WdcA"/></outline></body></opml>' % f.YOUTUBE):
    with tempfile.NamedTemporaryFile("w", encoding="utf8") as file:
        file.write(text); file.flush()
        assert f.resolve(file.name) == [{"title": "Uno, dos", "url": f.YOUTUBE + "UC7-YMmnc0ppcWmio8t1WdcA"}]
print("ok")
