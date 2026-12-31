pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// MilkPresets
// -----------
// The names of every .milk under media.presetDir — 14,536 of them here.
//
// Loaded by shelling out to `find` once, on demand, and never again: the
// list is a property of what's on disk, not of anything the shell does, and
// re-reading it costs a second of a cold cache. `request()` is what asks,
// and the visualiser menu calls it the first time its preset browser opens
// rather than at startup, because most sessions never open it.
//
// Names are stored exactly as the engine's own window title spells them —
// path relative to presetDir, no .milk — so a name read off the title, a
// name in the favourites list and a name in this list are the same string
// and never need converting.
Singleton {
    id: root

    property bool loading: false
    property var names: []
    readonly property int count: root.names.length

    function request() {
        if (root.loading || root.names.length > 0)
            return;
        root.loading = true;
        scan.running = true;
    }

    Process {
        id: scan

        // -printf is a GNU find extension; %P is the path with the starting
        // point stripped, which is exactly the relative form wanted. The cd
        // is what makes that starting point the preset directory, and it's
        // unquoted so the shell expands the leading ~.
        command: ["sh", "-c", "cd " + Settings.media.presetDir + " 2>/dev/null && find . -type f -name '*.milk' -printf '%P\\n' | sed 's/\\.milk$//' | LC_ALL=C sort"]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const out = [];
                for (const line of lines) {
                    if (line.length > 0)
                        out.push(line);
                }
                root.names = out;
                root.loading = false;
            }
        }
    }
}
