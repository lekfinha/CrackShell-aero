pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Lyrics
// ------
// Words for whatever is playing, from lrclib.net — the same open database
// LRCGET uses. Free, no key, and it answers with a .lrc when someone has
// timed one, which is the whole point: a line that lands on the beat is
// worth singing to, a wall of text isn't.
//
// Not from the player: tidal-hifi is a Chromium wrapper and its local API
// carries title, artist, album, art and position, nothing else. Nothing
// in MPRIS carries lyrics either.
//
// Fetched with curl rather than a QML network stack so a lookup is one
// process that either prints JSON or doesn't. Only the track's metadata
// leaves the machine, and the User-Agent says which shell is asking —
// lrclib asks for that.
Singleton {
    id: root

    readonly property string agent: "CrackShell (https://github.com/CaldeCrack/CrackShell)"

    // What a lookup is keyed on. Album is in there because lrclib matches
    // on it, and because two albums can carry the same song at different
    // lengths.
    readonly property string key: Media.artist + " / " + Media.title + " / " + Media.album

    // [{ time: seconds (-1 when the source has no timing), text }]
    property var lines: []
    property bool synced: false

    // "idle" | "loading" | "ok" | "none"
    property string state: "idle"

    readonly property bool available: root.lines.length > 0

    // Which line the song is on. -1 when there is no timing to follow.
    readonly property int currentLine: {
        if (!root.synced || root.lines.length === 0)
            return -1;

        const at = Media.position;
        let found = -1;
        for (let i = 0; i < root.lines.length; i++) {
            if (root.lines[i].time <= at)
                found = i;
            else
                break;
        }
        return found;
    }

    onKeyChanged: {
        root.lines = [];
        root.versions = [];
        root.version = -1;
        root.synced = false;
        root.state = "idle";
        debounce.restart();
    }

    // A track change can arrive in pieces (title first, album a moment
    // later), and each piece would otherwise be its own lookup.
    Timer {
        id: debounce
        interval: 700
        onTriggered: root.fetch()
    }

    function fetch() {
        if (Media.title.length === 0)
            return;
        root.state = "loading";
        lookup.running = false;
        lookup.running = true;
    }

    // Answers that had words are kept on disk, one file per track, so a song
    // is only ever asked for once. Misses aren't: lrclib grows, and the song
    // it didn't have today it may have tomorrow.
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/crackshell/lyrics"

    // $1 to $5 of every command here, and the file they name.
    readonly property var track: [Media.artist, Media.title, Media.album, root.agent, root.cacheDir]
    readonly property string cacheFile: 'f="$5/$(printf "%s\\n" "$1" "$2" "$3" | md5sum | cut -c1-32).json"; '

    // /api/get is the exact match; when it misses, /api/search is the
    // fuzzy one. Both in one process so there is one thing to wait on.
    readonly property string script: root.cacheFile + '[ -s "$f" ] && exec cat "$f"; exact=$(curl -sS --max-time 8 -G "https://lrclib.net/api/get" --data-urlencode "artist_name=$1" --data-urlencode "track_name=$2" --data-urlencode "album_name=$3" -H "User-Agent: $4" 2>/dev/null); case "$exact" in *TrackNotFound*|"") body=$(curl -sS --max-time 8 -G "https://lrclib.net/api/search" --data-urlencode "q=$1 $2" -H "User-Agent: $4" 2>/dev/null) ;; *) body=$exact ;; esac; if printf "%s" "$body" | jq -e "[.] | flatten | any(.syncedLyrics or .plainLyrics)" >/dev/null 2>&1; then mkdir -p "$5" && printf "%s" "$body" > "$f.$$" && mv "$f.$$" "$f"; fi; printf "%s" "$body"'

    Process {
        id: lookup

        command: ["sh", "-c", root.script, "sh", ...root.track]

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    root.state = "none";
                    return;
                }

                // /api/search answers with a list; prefer a hit that
                // actually has timings over the first one.
                let hit = data;
                if (Array.isArray(data))
                    hit = data.find(r => r.syncedLyrics) ?? data[0] ?? null;

                root._show(hit);
            }
        }
    }

    function _show(hit) {
        root.lines = hit?.syncedLyrics ? root.parseLrc(hit.syncedLyrics) : [];
        root.synced = root.lines.length > 0;
        if (!root.synced && hit?.plainLyrics)
            root.lines = hit.plainLyrics.split("\n").map(line => ({
                        time: -1,
                        text: line
                    }));
        root.state = root.lines.length > 0 ? "ok" : "none";
    }

    // The other versions lrclib has of the song, asked for the first time
    // someone wants one: wrong words, or timed for another recording. The
    // one left on screen is what the cache keeps from then on.
    property var versions: []
    property int version: -1

    function stepVersion(step) {
        if (others.running)
            return;
        if (root.versions.length === 0) {
            others.running = true;
            return;
        }
        root.version = (root.version + step + root.versions.length) % root.versions.length;
        const hit = root.versions[root.version];
        root._show(hit);
        Quickshell.execDetached(["sh", "-c", root.cacheFile + 'mkdir -p "$5" && printf "%s" "$6" > "$f.$$" && mv "$f.$$" "$f"', "sh", ...root.track, JSON.stringify(hit)]);
    }

    Process {
        id: others

        property string asked: ""

        command: ["sh", "-c", 'curl -sS --max-time 8 -G "https://lrclib.net/api/search" --data-urlencode "track_name=$2" --data-urlencode "artist_name=$1" -H "User-Agent: $4"', "sh", ...root.track]
        onStarted: asked = root.key

        stdout: StdioCollector {
            onStreamFinished: {
                if (others.asked !== root.key)
                    return;
                let data = [];
                try {
                    data = JSON.parse(text);
                } catch (e) {}
                if (!Array.isArray(data))
                    data = [];

                // Timed ones first, and among those whichever lasts what
                // this recording lasts. The same words twice are one.
                const seen = new Set();
                const off = hit => (hit.syncedLyrics ? 0 : 10000) + Math.abs((hit.duration ?? 0) - Media.length);
                root.versions = data.filter(hit => {
                    const words = hit.syncedLyrics || hit.plainLyrics;
                    return words && !seen.has(words) && seen.add(words);
                }).sort((a, b) => off(a) - off(b));

                // The next one after what is already up.
                const now = root.lines.map(line => line.text).join("\n");
                root.version = root.versions.findIndex(hit => (hit.syncedLyrics ? root.parseLrc(hit.syncedLyrics).map(line => line.text).join("\n") : hit.plainLyrics) === now);
                if (root.versions.length > 0)
                    root.stepVersion(1);
            }
        }
    }

    // "[mm:ss.xx] words", with a line allowed to carry several stamps —
    // a chorus is written once and pointed at from each time it lands.
    function parseLrc(lrc) {
        const out = [];
        for (const raw of lrc.split("\n")) {
            const text = raw.replace(/\[\d+:\d+(?:[.:]\d+)?\]/g, "").trim();
            const stamps = raw.match(/\[(\d+):(\d+)(?:[.:](\d+))?\]/g) ?? [];
            for (const stamp of stamps) {
                const parts = /\[(\d+):(\d+)(?:[.:](\d+))?\]/.exec(stamp);
                const hundredths = parts[3] ? Number(parts[3].padEnd(2, "0").slice(0, 2)) : 0;
                out.push({
                    time: Number(parts[1]) * 60 + Number(parts[2]) + hundredths / 100,
                    text: text
                });
            }
        }
        out.sort((a, b) => a.time - b.time);
        return out;
    }
}
