#!/usr/bin/env python3
"""Reads RSS and Atom for services/Feeds.qml.

  feeds.py fetch STATE CACHE   newest items of every source in STATE, as JSON
  feeds.py cached STATE CACHE  the same from the last reading, without asking
  feeds.py add TEXT            what TEXT stands for, as JSON [{title, url}]

TEXT is a YouTube channel (@handle or address), a feed, a page that links to
one, or a file: an OPML, or the subscriptions CSV Google Takeout gives.
"""
import csv
import gzip
import html
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from io import BytesIO

LIMIT = 6 << 20
YOUTUBE = "https://www.youtube.com/feeds/videos.xml?channel_id="
KEEP, SHOWN = 30, 300


def web(url):
    return url if re.match(r"https?://[^/\s]+", url or "") else ""


def get(url):
    if not web(url):
        raise ValueError("not a web address")
    request = urllib.request.Request(url, headers={
        "User-Agent": "Mozilla/5.0 (X11; Linux x86_64) CrackShell",
        "Accept-Encoding": "gzip", "Cookie": "SOCS=CAI"} if "youtube.com/" in url else {
        "User-Agent": "Mozilla/5.0 (X11; Linux x86_64) CrackShell", "Accept-Encoding": "gzip"})
    with urllib.request.urlopen(request, timeout=15) as answer:
        body, final = answer.read(LIMIT), answer.url
        if answer.headers.get("Content-Encoding") == "gzip":
            body = gzip.GzipFile(fileobj=BytesIO(body)).read(LIMIT)
    return body, final


def plain(text):
    return " ".join(html.unescape(re.sub(r"<[^>]+>", "", html.unescape(text or ""))).split())


def when(text):
    """Epoch ms, 0 when the feed doesn't say."""
    text = (text or "").strip()
    for read in (parsedate_to_datetime, lambda t: datetime.fromisoformat(t.replace("Z", "+00:00"))):
        try:
            date = read(text)
            return int((date if date.tzinfo else date.replace(tzinfo=timezone.utc)).timestamp() * 1000)
        except (ValueError, TypeError, IndexError, OverflowError):
            pass
    return 0


def parse(body, base=""):
    """(title, items) of an RSS or Atom document; ValueError if it is neither."""
    try:
        root = ET.fromstring(body)
    except ET.ParseError as problem:
        raise ValueError(str(problem))
    for node in root.iter():  # namespaces say nothing here that names don't
        node.tag = node.tag.rsplit("}", 1)[-1] if isinstance(node.tag, str) else ""
    if root.tag not in ("rss", "RDF", "feed"):
        raise ValueError("not a feed")
    channel = root if root.tag == "feed" else root.find("channel")
    if channel is None:
        raise ValueError("not a feed")

    items = []
    for entry in [n for n in root.iter() if n.tag in ("item", "entry")]:
        link = ""
        for node in entry.findall("link"):
            if node.get("rel", "alternate") == "alternate" and not link:
                link = node.get("href") or node.text or ""
        guid = entry.findtext("guid") or entry.findtext("id") or ""
        link = web(urllib.parse.urljoin(base, (link or guid).strip()))
        if not link:
            continue
        picture = ""
        for node in entry.iter():
            if node.tag == "thumbnail" or (node.tag in ("enclosure", "content") and
                                           (node.get("type", "").startswith("image/") or node.get("medium") == "image")):
                picture = web(node.get("url"))
                if picture:
                    break
        if not picture:
            written = "".join(entry.findtext(t) or "" for t in ("encoded", "description", "content"))
            picture = web(html.unescape((re.search(r'<img[^>]+src="([^"]+)"', written) or [0, ""])[1]))
        items.append({
            "link": link,
            "title": plain(entry.findtext("title")) or link,
            # hqdefault has black bars above and below; this one is 16:9.
            "image": picture.replace("/hqdefault.jpg", "/mqdefault.jpg") if "ytimg.com/" in picture else picture,
            "date": next(filter(None, (when(entry.findtext(t)) for t in ("published", "pubDate", "date", "updated"))), 0),
        })
    return plain(channel.findtext("title")), items


def merge(old, items, now):
    """`found` is when an item was first seen, so one that a feed lists late is
    still new; a source's first reading brings nothing new, only its past."""
    known = {i["link"]: i["found"] for i in old or []}
    for item in items:
        item["found"] = known.get(item["link"], item["date"] if old is None else now)
        item["date"] = item["date"] or item["found"]
    return sorted(items, key=lambda i: -i["date"])[:KEEP]


def load(path, default):
    try:
        with open(path, encoding="utf8") as file:
            return json.load(file)
    except (OSError, ValueError):
        return default


def fetch(state, cache_path):
    sources = load(state, {}).get("sources") or []
    cache, now = load(cache_path, {}), int(time.time() * 1000)

    def read(source):
        url = source["url"]
        before = cache.get(url)
        try:
            title, items = parse(*get(url))
            return url, {"title": title or source["title"],
                         "items": merge(before and before["items"], items, now)}, False
        except Exception:  # whatever one site does, the others still come
            return url, before, True

    # Eight at a time is a browser's manners, not a scraper's.
    with ThreadPoolExecutor(8) as pool:
        results = list(pool.map(read, sources))
    fresh = {url: entry for url, entry, _ in results if entry}
    os.makedirs(os.path.dirname(cache_path), exist_ok=True)
    with open(cache_path + ".new", "w", encoding="utf8") as file:
        json.dump(fresh, file, ensure_ascii=False)
    os.replace(cache_path + ".new", cache_path)
    show(state, fresh, [url for url, _, failed in results if failed])


def show(state, cache, failed):
    state = load(state, {})
    wanted = {source["url"] for source in state.get("sources") or []}
    items = [dict(item, source=entry["title"]) for url, entry in cache.items() if url in wanted
             for item in entry["items"] if state.get("shorts") or "youtube.com/shorts/" not in item["link"]]
    items.sort(key=lambda i: -i["date"])
    print(json.dumps({"items": items[:SHOWN], "failed": failed}, ensure_ascii=False))


def from_file(path):
    with open(path, encoding="utf-8-sig") as file:
        text = file.read(LIMIT)
    if "<opml" in text[:2000].lower():
        return [{"title": o.get("title") or o.get("text") or o.get("xmlUrl"), "url": o.get("xmlUrl")}
                for o in ET.fromstring(text.encode()).iter("outline") if web(o.get("xmlUrl"))]
    return [{"title": row[2], "url": YOUTUBE + row[0]}
            for row in csv.reader(text.splitlines()) if len(row) > 2 and re.fullmatch(r"UC[\w-]{22}", row[0])]


def resolve(text):
    text = text.strip()
    if os.path.isfile(os.path.expanduser(text)):
        return from_file(os.path.expanduser(text))
    if re.fullmatch(r"UC[\w-]{22}", text):
        text = YOUTUBE + text
    elif "://" not in text:
        # "@canal" or a channel's bare name; anything with a dot is a site.
        text = "https://" + text if "." in text and not text.startswith("@") else \
            "https://www.youtube.com/@" + urllib.parse.quote(text.lstrip("@").replace(" ", ""))
    body, final = get(text)
    try:
        return [{"title": parse(body)[0] or final, "url": final}]
    except ValueError:
        pass
    page, url = body.decode("utf8", "replace"), ""
    for tag in re.findall(r"<link\b[^>]*>", page):
        if re.search(r"application/(rss|atom)\+xml", tag):
            url = html.unescape((re.search(r'href=["\']?([^"\' >]+)', tag) or [0, ""])[1])
            break
    if not url and urllib.parse.urlsplit(final).hostname in ("www.youtube.com", "m.youtube.com", "youtube.com"):
        channel = re.search(r'"(?:externalId|channelId)":"(UC[\w-]{22})"', page)
        url = channel and YOUTUBE + channel[1]
    if not url:
        return []
    url = urllib.parse.urljoin(final, url)
    return [{"title": parse(get(url)[0])[0] or url, "url": url}]


if __name__ == "__main__":
    if sys.argv[1] == "fetch":
        fetch(sys.argv[2], sys.argv[3])
    elif sys.argv[1] == "cached":
        show(sys.argv[2], load(sys.argv[3], {}), [])
    else:
        try:
            found = resolve(sys.argv[2])
        except Exception:
            found = []
        print(json.dumps(found, ensure_ascii=False))
