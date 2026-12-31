#!/usr/bin/env -S uv run --quiet --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["youtube-transcript-api"]
# ///
"""transcript.py FOLDER URL -> FOLDER/<title>.md with what is said in it.

Says {"file", "title", "words"} or {"error"}, for services/Transcripts.qml.
Stands for the user's markytdown, without all of markitdown behind it.
"""
import functools
import json
import re
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path


def video_id(text):
    found = re.search(r"(?:[?&]v=|youtu\.be/|/shorts/|/live/|/embed/)([\w-]{11})(?![\w-])", text) or re.fullmatch(r"([\w-]{11})", text.strip())
    return found[1] if found else ""


def file_name(title):
    """Any title, as a name every file system takes."""
    name = re.sub(r'[\x00-\x1f\\/*?:"<>|]', "_", title).strip(" .")
    return name.encode()[:200].decode(errors="ignore") or "video"


def paragraphs(pieces):
    """Subtitle lines (text, start, duration) joined where the voice rests, or
    at the end of a sentence once there is enough of it."""
    out, now, before = [], "", None
    for text, start, duration in pieces:
        text = " ".join(text.split())
        rest = before is not None and start - before > 2.5
        if now and (rest and len(now) > 200 or len(now) > 600 and now[-1] in ".?!\u2026" or len(now) > 1500):
            out.append(now)
            now = ""
        now = (now + " " + text).strip()
        before = start + duration
    return out + [now] if now else out


def subtitles(video):
    import requests
    from youtube_transcript_api import YouTubeTranscriptApi
    session = requests.Session()
    session.request = functools.partial(session.request, timeout=15)
    offered = list(YouTubeTranscriptApi(http_client=session).list(video))
    # In the language that is spoken, which is that of the automatic ones;
    # somebody's own subtitles in it beat those.
    spoken = next((t.language_code for t in offered if t.is_generated), offered[0].language_code)
    best = min(offered, key=lambda t: (t.language_code.split("-")[0] != spoken.split("-")[0], t.is_generated))
    return paragraphs([(s.text, s.start, s.duration) for s in best.fetch()])


def main(folder, url):
    import youtube_transcript_api as api
    video = video_id(url)
    if not video:
        return {"error": "address"}
    link = "https://www.youtube.com/watch?v=" + video
    try:
        with urllib.request.urlopen("https://www.youtube.com/oembed?format=json&url=" + urllib.parse.quote(link, ""), timeout=15) as answer:
            about = json.load(answer)
    except (OSError, ValueError):
        about = {}
    title, channel = about.get("title") or video, about.get("author_name") or ""
    for wait in (3, 8, 0):
        try:
            text = subtitles(video)
            break
        except (api.TranscriptsDisabled, api.NoTranscriptFound, api.VideoUnavailable, api.VideoUnplayable, api.AgeRestricted, IndexError):
            return {"error": "none", "title": title}
        except (api.YouTubeTranscriptApiException, OSError) as problem:
            # YouTube turns away who asks too often, for a moment or for longer.
            if not wait:
                return {"error": "refused", "title": title, "detail": type(problem).__name__}
            time.sleep(wait)
    folder = Path(folder).expanduser()
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / (file_name(title) + ".md")
    path.write_text("# %s\n\n%s**Enlace:** %s\n\n%s\n" % (title, "**Canal:** %s  \n" % channel if channel else "", link, "\n\n".join(text)), encoding="utf8")
    return {"file": str(path), "title": title, "words": sum(len(p.split()) for p in text)}


if __name__ == "__main__":
    try:
        said = main(sys.argv[1], sys.argv[2])
    except Exception as problem:
        said = {"error": "failed", "detail": str(problem)[:200]}
    print(json.dumps(said, ensure_ascii=False))
