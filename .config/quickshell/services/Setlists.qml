pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Tidal playlists out of setlist.fm setlists. services/scripts/setlist.py does
// it; this runs it and keeps what it says, so closing the popup halfway
// doesn't stop it.
Singleton {
    id: root

    property bool hasKey: false
    readonly property bool running: maker.running
    property string name: ""
    property int total: 0
    // [{ title, artist, found }], found is empty when Tidal doesn't have it.
    property var songs: []
    property string url: ""
    property string loginUrl: ""
    // "", or what went wrong: key, address, empty, nothing, failed.
    property string error: ""
    // Somebody is looking at it, so there's no need to tell them.
    property bool watched: false

    readonly property int missing: root.songs.filter(s => !s.found).length
    readonly property var _script: ["uv", "run", "--quiet", "--script", Quickshell.shellDir + "/services/scripts/setlist.py"]

    function make(text) {
        const urls = text.split(/\s+/).filter(t => t);
        if (!urls.length || root.running)
            return;
        root._clear();
        maker.exec(root._script.concat(urls));
    }

    function stop() {
        maker.stopped = true;
        maker.running = false;
    }

    function setKey(key) {
        if (key.trim())
            keeper.exec(root._script.concat(["--key", key.trim()]));
    }

    function _clear() {
        root.name = root.url = root.error = root.loginUrl = "";
        root.total = 0;
        root.songs = [];
        maker.stopped = false;
    }

    function _heard(line) {
        let said;
        try {
            said = JSON.parse(line);
        } catch (e) {
            return;
        }
        if (said.step === "songs") {
            root.name = said.name;
            root.total = said.total;
        } else if (said.step === "login") {
            root.loginUrl = said.url;
            Quickshell.execDetached(["xdg-open", said.url]);
        } else if (said.step === "song") {
            root.loginUrl = "";
            root.songs = [...root.songs, said];
        } else if (said.step === "done") {
            root.url = said.url;
            root._tell(Strings.tr("setlist.done"), root.name);
        } else if (said.step === "error") {
            root.error = said.text;
            if (said.text === "key")
                root.hasKey = false;
            root._tell(Strings.tr("tools.setlist"), Strings.tr("setlist.error." + said.text));
        }
    }

    function _tell(summary, body) {
        if (!root.watched)
            Notifications.notify({
                appName: "Tidal",
                summary,
                body
            });
    }

    Process {
        id: maker

        property bool stopped: false

        stdout: SplitParser {
            onRead: line => root._heard(line)
        }
        // Gone without a word: no uv, no network the first time.
        onRunningChanged: if (!running && !stopped && !root.url && !root.error)
            root._heard('{"step":"error","text":"failed"}')
    }

    Process {
        id: keeper

        command: root._script.concat(["--check"])
        running: true
        stdout: SplitParser {
            onRead: line => root.hasKey = JSON.parse(line).there
        }
    }
}
