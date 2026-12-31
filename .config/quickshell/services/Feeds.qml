pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What the feed sidebar reads: YouTube channels, or anything else with RSS or
// Atom. The reading itself is services/scripts/feeds.py; this keeps the list
// of sources, asks once an hour and knows which items haven't been seen.
Singleton {
    id: root

    readonly property string _state: Quickshell.env("HOME") + "/.local/state/quickshell/feeds.json"
    readonly property string _cache: Quickshell.env("HOME") + "/.cache/crackshell/feeds.json"
    readonly property var _script: ["python3", "-IB", Quickshell.shellDir + "/services/scripts/feeds.py"]

    // [{ title, url }]
    readonly property var sources: adapter.sources
    readonly property bool shorts: adapter.shorts
    // [{ link, title, image, date, found, source }], newest first.
    property var items: []
    // Addresses that didn't answer the last time.
    property var failed: []

    readonly property int unseen: root.items.filter(i => i.found > adapter.seen).length
    readonly property double seen: adapter.seen
    readonly property bool loading: reader.running && reader.asking
    readonly property bool adding: adder.running
    // How many the last add() brought; -1 while there is nothing to say.
    property int added: -1

    function markSeen() {
        adapter.seen = Date.now();
    }

    function refresh() {
        root._read(true);
    }

    function add(text) {
        if (!text.trim() || adder.running)
            return;
        root.added = -1;
        adder.exec(root._script.concat(["add", text]));
    }

    function remove(url) {
        adapter.sources = root.sources.filter(s => s.url !== url);
        root._read(false);
    }

    function setShorts(on) {
        adapter.shorts = on;
        root._read(false);
    }

    // From the network, or from what the last reading left on disk.
    function _read(ask) {
        // The script reads the list from the file, which has to be there first.
        file.waitForJob();
        reader.asking = ask;
        reader.exec(root._script.concat([ask ? "fetch" : "cached", root._state, root._cache]));
    }

    FileView {
        id: file

        path: root._state
        blockLoading: true
        blockWrites: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter

            property var sources: []
            property bool shorts: false
            property double seen: 0
        }
    }

    Process {
        id: reader

        property bool asking: false

        stdout: StdioCollector {
            onStreamFinished: {
                // Empty when a newer reading cut this one short.
                if (!text)
                    return;
                const got = JSON.parse(text);
                root.items = got.items;
                if (reader.asking)
                    root.failed = got.failed;
            }
        }
    }

    Process {
        id: adder

        stdout: StdioCollector {
            onStreamFinished: {
                const have = new Set(root.sources.map(s => s.url));
                const fresh = JSON.parse(text || "[]").filter(s => !have.has(s.url) && have.add(s.url));
                root.added = fresh.length;
                if (fresh.length) {
                    adapter.sources = [...fresh, ...root.sources];
                    root.refresh();
                }
            }
        }
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", root._state.replace(/\/[^\/]*$/, "")]);
        root._read(false);
    }

    // A little after login, when the network is up, and then once an hour.
    Timer {
        interval: 20000
        running: root.sources.length > 0
        onTriggered: root.refresh()
    }

    Timer {
        interval: 60 * 60 * 1000
        running: root.sources.length > 0
        repeat: true
        onTriggered: root.refresh()
    }
}
