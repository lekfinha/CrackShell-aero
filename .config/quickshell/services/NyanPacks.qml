pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Nyan Cats brought in from the player's settings, on top of the ones that
// ship with the shell. assets/icons/nyan/import.py does the work — download,
// find the sprite sheet, slice it, write packs.json — and this reads the
// result. They live in the user's data directory, not in the shell's.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.local/share/crackshell/nyan/"
    readonly property string script: Quickshell.shellDir + "/assets/icons/nyan/import.py"

    // [{ key, name, note, catWidth, catHeight, catTop, tileWidth, tileHeight }]
    property var packs: []

    readonly property bool busy: importer.running
    // "" | "ok" | "missing" | "download" | "big" | "sheet" | "no rainbow" | "failed"
    property string outcome: ""

    // Fires with the new pack's key.
    signal imported(string key)

    function find(key) {
        return root.packs.find(p => p.key === key) ?? null;
    }

    function add(source, name, note) {
        if (root.busy)
            return;
        root.outcome = "";
        importer.command = ["python3", "-I", root.script, source, name, note];
        importer.running = true;
    }

    function remove(key) {
        Quickshell.execDetached(["python3", "-I", root.script, "--remove", key]);
    }

    FileView {
        path: root.dir + "packs.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.packs = JSON.parse(text());
            } catch (e) {
                root.packs = [];
            }
        }

        // The very first import creates the file, which a watch on a path
        // that didn't exist doesn't see.
        id: file
    }

    Process {
        id: importer

        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }

        onExited: code => {
            if (code === 0) {
                root.outcome = "ok";
                file.reload();
                root.imported(out.text.trim());
                return;
            }
            const reason = err.text.trim();
            root.outcome = ["missing", "download", "big", "sheet", "no rainbow"].indexOf(reason) >= 0 ? reason : "failed";
        }
    }
}
