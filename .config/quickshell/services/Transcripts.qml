pragma Singleton

import QtCore as Core
import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// What is said in YouTube videos, as Markdown files. Several addresses are
// taken one after the other by services/scripts/transcript.py.
Singleton {
    id: root

    readonly property string folder: (Settings.transcripts.folder || Core.StandardPaths.writableLocation(Core.StandardPaths.DocumentsLocation).toString().replace("file://", "") + "/" + Strings.tr("transcript.folder")).replace(/^~/, Quickshell.env("HOME"))
    // [{ title, file, words }] or [{ title, error }], newest first.
    property var done: []
    property var waiting: []
    readonly property bool running: writer.running || root.waiting.length > 0
    property bool watched: false

    function add(text) {
        root.waiting = [...root.waiting, ...text.split(/\s+/).filter(t => t)];
        root._next();
    }

    function open(entry) {
        Quickshell.execDetached(["xdg-open", entry.file]);
    }

    function copy(entry) {
        Quickshell.execDetached(["sh", "-c", 'wl-copy < "$1"', "sh", entry.file]);
    }

    function openFolder() {
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && xdg-open "$1"', "sh", root.folder]);
    }

    function _next() {
        if (writer.running || !root.waiting.length)
            return;
        writer.url = root.waiting[0];
        writer.said = false;
        root.waiting = root.waiting.slice(1);
        writer.exec(["uv", "run", "--quiet", "--script", Quickshell.shellDir + "/services/scripts/transcript.py", root.folder, writer.url]);
    }

    function _heard(entry) {
        writer.said = true;
        entry.title = entry.title || writer.url;
        root.done = [entry, ...root.done.filter(e => !e.file || e.file !== entry.file)].slice(0, 20);
        if (!root.watched)
            Notifications.notify({
                appName: "YouTube",
                summary: Strings.tr(entry.error ? "transcript.error." + entry.error : "transcript.done"),
                body: entry.title
            });
    }

    Process {
        id: writer

        property string url: ""
        property bool said: false

        stdout: SplitParser {
            onRead: line => {
                try {
                    root._heard(JSON.parse(line));
                } catch (e) {}
            }
        }
        onRunningChanged: if (!running) {
            if (!said)
                root._heard({
                    error: "failed"
                });
            Qt.callLater(root._next);
        }
    }
}
