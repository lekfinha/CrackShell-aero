pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "proc.js" as Proc

// What the task manager shows. Reads /proc once a second and only while
// `active`, which its window sets — nobody looking, nothing running.
Singleton {
    id: root

    property bool active: false
    property int interval: 1000
    readonly property int samples: 60

    property var data: null
    property int tick: 0
    // One history per line of /proc/stat: the total first, then each core.
    property var cpuHistory: []
    property var memHistory: []
    // Interface name -> { down: [], up: [] }
    property var netHistory: ({})

    readonly property real cpu: data?.cpus[0] ?? 0
    readonly property real memTotal: data?.mem.MemTotal ?? 0
    readonly property real memUsed: memTotal - (data?.mem.MemAvailable ?? 0)
    readonly property real mem: memTotal > 0 ? 100 * memUsed / memTotal : 0
    property int ownUid: -2 // until the first read

    // Asks nicely unless told otherwise. By pid and nothing else.
    function end(pid, force) {
        Quickshell.execDetached(["kill", force ? "-KILL" : "-TERM", String(pid)]);
    }

    function _push(list, value) {
        const next = (list ?? []).slice(1 - root.samples);
        next.push(value);
        return next;
    }

    onActiveChanged: if (!active) {
        data = null;
        cpuHistory = [];
        memHistory = [];
        netHistory = {};
    }

    Timer {
        interval: root.interval
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }

    Process {
        id: reader
        command: ["sh", "-c", "id -u; cat /proc/stat; echo @@; cat /proc/meminfo; echo @@; cat /proc/net/dev; echo @@; cat /proc/uptime; echo @@; cat /proc/[0-9]*/stat 2>/dev/null; echo @@; ps -ww -eo pid=,uid=,user:32=,args="]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.active)
                    return;
                const first = root.data === null;
                const now = Proc.parse(text, root.data);
                if (!now)
                    return;
                root.ownUid = parseInt(text);
                root.data = now;
                // The first read has nothing to be a difference from.
                if (first)
                    return;
                root.cpuHistory = now.cpus.map((v, i) => root._push(root.cpuHistory[i], v));
                root.memHistory = root._push(root.memHistory, root.mem);
                const net = {};
                for (const n of now.net)
                    net[n.name] = {
                        down: root._push(root.netHistory[n.name]?.down, n.down),
                        up: root._push(root.netHistory[n.name]?.up, n.up)
                    };
                root.netHistory = net;
                root.tick++;
            }
        }
    }
}
