pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The shell's own programs: real windows, opened from a button or with
//   qs ipc call windows toggle taskManager
// Each one exists only while it is open.
Singleton {
    id: root

    property bool taskManager: false

    property bool power: false
    property bool tablet: false

    readonly property var names: ["taskManager", "power", "tablet"]

    function toggle(name) {
        if (root.names.indexOf(name) >= 0)
            root[name] = !root[name];
    }

    IpcHandler {
        target: "windows"

        function toggle(name: string): void {
            root.toggle(name);
        }
    }

    LazyLoader {
        active: root.taskManager

        TaskManager {
            onDismissed: root.taskManager = false
        }
    }

    LazyLoader {
        active: root.power

        PowerOptions {
            onDismissed: root.power = false
        }
    }

    LazyLoader {
        active: root.tablet

        TabletWindow {
            onDismissed: root.tablet = false
        }
    }
}
