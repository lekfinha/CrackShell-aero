pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// MediaColors
// -----------
// The media tab's palette, taken from the cover of whatever is playing
// instead of from the wallpaper.
//
// Everything else in the shell is themed off the wallpaper by matugen, on
// a file Hyprland and every app source. That's the right answer for the
// desktop and the wrong one for the player: the card is mostly album art,
// and a palette built from a landscape sitting on top of it looks like two
// programs. So the same tool is run again, on the cover, into memory only
// — --dry-run writes nothing, and nothing outside this tab reads it.
//
// `md3` falls back to the wallpaper's palette whenever there's no cover to
// read (nothing playing, or a player that only gives an http URL), so a
// consumer can bind to it unconditionally.
Singleton {
    id: root

    // Carries the revision fragment Media puts on the end, which is what
    // makes this re-run on a track change: the path itself is fixed for
    // some players.
    readonly property string coverUrl: Media.artUrlLarge

    readonly property string coverPath: {
        if (!root.coverUrl.startsWith("file://"))
            return "";
        return decodeURIComponent(root.coverUrl.slice(7).split("#")[0]);
    }

    // The parsed palette, or null while there isn't one.
    property var cover: null

    readonly property var md3: root.cover ?? Colors.md3

    // On the url, not the path: for players that keep their cover at a
    // fixed location the path never changes, and only the revision on the
    // end says the track did.
    onCoverUrlChanged: debounce.restart()

    // Covers the two revisions Media ticks per track, and any burst of
    // track changes from someone holding down "next".
    Timer {
        id: debounce
        interval: 400
        onTriggered: {
            if (root.coverPath.length === 0)
                return;
            generate.running = false;
            generate.running = true;
        }
    }

    Process {
        id: generate

        // --source-color-index 0 is what the wallpaper script passes, so a
        // cover with several candidate colours is resolved the same way the
        // rest of the theme would resolve it.
        command: ["matugen", "image", root.coverPath, "--json", "hex", "--dry-run", "-q", "--source-color-index", "0"]

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.length === 0)
                    return;

                let parsed;
                try {
                    parsed = JSON.parse(text);
                } catch (e) {
                    return;
                }

                // matugen hands back every mode; "default" is the one it
                // resolved for the current light/dark setting.
                const colors = parsed.colors ?? {};
                const out = {};
                for (const name in colors)
                    out[name] = colors[name].default?.color ?? "";
                root.cover = out;
            }
        }
    }
}
