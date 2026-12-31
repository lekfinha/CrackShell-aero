pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Coins from Club Penguin Journey's mine. The work is services/scripts/
// mining.py; it lives here so it goes on with the popup closed.
Singleton {
    id: root

    readonly property bool running: worker.running
    // starting | walking | mining | hidden
    property string state: ""
    property string error: ""
    property int cycle: 0
    property int remaining: 0
    // "x,y wxh", as slurp says it.
    readonly property string area: Settings.mining.area
    readonly property var _box: root.area.match(/^(-?\d+),(-?\d+) (\d+)x(\d+)$/)
    readonly property bool hasArea: !!root._box
    readonly property string areaText: root.hasArea ? root._box[3] + " × " + root._box[4] : ""

    signal picked

    function pick() {
        picker.running = true;
    }

    function start() {
        if (!root.hasArea || worker.running)
            return;
        root.error = "";
        root.state = "starting";
        root.cycle = 0;
        root.remaining = 0;
        worker.exec(["python3", Quickshell.shellDir + "/services/scripts/mining.py", ...root._box.slice(1), Settings.mining.walk, Settings.mining.mine, Settings.mining.jitter].map(String));
    }

    function stop() {
        worker.running = false;
    }

    Process {
        id: picker

        command: ["slurp", "-d"]
        stdout: StdioCollector {
            onStreamFinished: {
                const box = this.text.trim();
                // A click without dragging is a region of nothing.
                if (/ \d{2,}x\d{2,}$/.test(box))
                    Settings.mining.area = box;
                root.picked();
            }
        }
    }

    Process {
        id: worker

        stdout: SplitParser {
            onRead: line => {
                const said = JSON.parse(line);
                if (said.error) {
                    root.error = said.error;
                    return;
                }
                root.state = said.state;
                root.cycle = said.cycle;
                root.remaining = said.seconds;
            }
        }
        onExited: code => {
            if (code && !root.error)
                root.error = "failed";
            root.state = "";
            if (root.error)
                Notifications.notify({
                    appName: Strings.tr("tools.mining"),
                    summary: Strings.tr("mining.stopped"),
                    body: Strings.tr("mining.error." + root.error)
                });
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.remaining > 0 && root.running
        onTriggered: root.remaining--
    }
}
