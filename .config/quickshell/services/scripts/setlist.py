#!/usr/bin/env -S uv run --quiet --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["httpx", "tidalapi"]
# ///
"""A Tidal playlist out of one or more setlist.fm setlists, in order.

  setlist.py [--dry] URL...    makes it; --dry only looks the songs up
  setlist.py --key KEY         keeps the setlist.fm API key
  setlist.py --check           says whether there is a key

Comes from the user's own tidalsetlists; what it says is JSON, one event a
line, for services/Setlists.qml. Checked by checks/setlist.py.
"""
import difflib
import json
import os
import re
import sys
import unicodedata
from datetime import datetime
from pathlib import Path

# The key and the Tidal session: secrets, so neither in the repository nor
# readable by anybody else.
STORE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "quickshell/setlist.json"
WRONG = ("karaoke", "tribute", "made famous by", "cover")


def say(step, **what):
    print(json.dumps({"step": step, **what}, ensure_ascii=False), flush=True)


def load():
    try:
        return json.loads(STORE.read_text())
    except (OSError, ValueError):
        return {}


def save(**what):
    STORE.parent.mkdir(parents=True, exist_ok=True)
    new = STORE.with_suffix(".new")
    with open(os.open(new, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as file:
        json.dump({**load(), **what}, file)
    new.replace(STORE)


def normalize(text):
    text = unicodedata.normalize("NFKD", text or "")
    # Only the accents go: a title in Japanese or Cyrillic has to stay one.
    text = "".join(c for c in text if not unicodedata.combining(c)).lower()
    return " ".join(re.sub(r"[^\w ]+", " ", text).split())


def plain_title(title):
    """Without what a release adds: (Remastered 2021), [Live], - 2009 Remaster."""
    return re.sub(r"\s*[(\[].*?[)\]]|\s+-\s+.*$", "", title).strip() or title


def similarity(a, b):
    return difflib.SequenceMatcher(None, normalize(a), normalize(b)).ratio()


def setlist_id(text):
    text = re.sub(r"[?#].*$", "", text.strip())
    found = re.search(r"-([0-9a-fA-F]{5,10})\.html$", text) or re.fullmatch(r"([0-9a-fA-F]{5,10})", text)
    return found[1].lower() if found else ""


def songs_of(setlist):
    """In order, medleys taken apart, without what was played from tape."""
    artist = setlist.get("artist", {}).get("name", "")
    return [{"title": part.strip(), "artist": artist, "cover": (song.get("cover") or {}).get("name", "")}
            for block in setlist.get("sets", {}).get("set", []) for song in block.get("song", [])
            if not song.get("tape") for part in re.split(r" / | > ", song.get("name", "")) if part.strip()]


def score(name, artists, title, artist):
    """0 for another song: the right artist alone doesn't make it the song."""
    same = max(similarity(title, name), similarity(plain_title(title), plain_title(name)))
    if same < 0.6:
        return 0
    both = normalize(name + " " + artists)
    wrong = any(word in both and word not in normalize(title + " " + artist) for word in WRONG)
    # A name inside a longer list of artists is still that artist.
    who = 1 if normalize(artist) and normalize(artist) in normalize(artists) else similarity(artist, artists)
    return same * 0.6 + who * 0.4 - (0.4 if wrong else 0) - (0.05 if " live" in " " + both and "live" not in normalize(title) else 0)


def find(session, song):
    for artist in filter(None, dict.fromkeys((song["artist"], song["cover"]))):
        best, points = None, 0.65
        for query in (artist + " " + song["title"], song["title"]):
            for track in session.search(query).get("tracks", []):
                if not getattr(track, "available", True):
                    continue
                value = score(track.name, ", ".join(a.name for a in track.artists or []), song["title"], artist)
                if value > points:
                    best, points = track, value
            if best:
                return best
    return None


def log_in():
    import tidalapi
    session, kept = tidalapi.Session(), load().get("session")
    if kept:
        try:
            expiry = datetime.fromisoformat(kept["expiry_time"]) if kept.get("expiry_time") else None
            session.load_oauth_session(kept["token_type"], kept["access_token"], kept.get("refresh_token"), expiry)
            if not session.check_login() and kept.get("refresh_token") and session.token_refresh(kept["refresh_token"]):
                session.load_oauth_session(session.token_type, session.access_token, kept["refresh_token"], session.expiry_time)
        except Exception:
            pass
    if not kept or not session.check_login():
        session = tidalapi.Session()
        link, done = session.login_oauth()
        url = link.verification_uri_complete
        say("login", url=url if url.startswith("http") else "https://" + url)
        done.result()
    save(session={"token_type": session.token_type, "access_token": session.access_token, "refresh_token": session.refresh_token,
                  "expiry_time": session.expiry_time.isoformat() if session.expiry_time else None})
    return session


def make(texts, dry):
    import httpx
    key = load().get("key")
    if not key:
        return say("error", text="key")
    songs = []
    for text in texts:
        answer = httpx.get("https://api.setlist.fm/rest/1.0/setlist/" + setlist_id(text),
                           headers={"Accept": "application/json", "x-api-key": key}, timeout=15) if setlist_id(text) else None
        if answer is None or answer.status_code == 404:
            return say("error", text="address")
        if answer.status_code in (401, 403):
            return say("error", text="key")
        answer.raise_for_status()
        songs += songs_of(answer.json())
    if not songs:
        return say("error", text="empty")
    # "Artist (year-month-day)" for one, all of them for a festival.
    name = "%s (%s)" % (" + ".join(dict.fromkeys(s["artist"] for s in songs)), datetime.now().strftime("%Y-%m-%d"))
    say("songs", name=name, total=len(songs))
    session, tracks = log_in(), []
    for song in songs:
        track = find(session, song)
        if track:
            tracks.append(track.id)
        say("song", title=song["title"], artist=song["artist"],
            found="%s \u00b7 %s" % (track.name, ", ".join(a.name for a in track.artists)) if track else "")
    if not tracks:
        return say("error", text="nothing")
    if dry:
        return say("done", url="", added=len(tracks))
    playlist = session.user.create_playlist(name, "\n".join(texts))
    for i in range(0, len(tracks), 25):
        playlist.add(tracks[i:i + 25])
    say("done", url="https://tidal.com/browse/playlist/%s" % playlist.id, added=len(tracks))


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["--key"]:
        save(key=args[1].strip())
    elif args == ["--check"]:
        pass
    else:
        try:
            make([a for a in args if a != "--dry"], "--dry" in args)
        except Exception as problem:
            say("error", text="failed", detail=str(problem)[:200])
        sys.exit()
    say("key", there=bool(load().get("key")))
