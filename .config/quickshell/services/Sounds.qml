pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

import qs.config

// The Windows 7 sound scheme: what the shell plays when things happen. Each
// of `events` can be turned off in Preferences (Settings.sounds.off).
Singleton {
    id: root

    readonly property var events: ["startup", "notify", "device", "battery", "trash", "volume"]
    // What stands for each in Preferences.
    readonly property var samples: ({
            startup: "startup",
            notify: "balloon",
            device: "device-in",
            battery: "battery-low",
            trash: "recycle",
            volume: "ding"
        })

    // Copied by index: JsonAdapter's lists aren't JS Arrays.
    readonly property var off: {
        const saved = Settings.sounds.off, out = [];
        for (let i = 0; i < (saved?.length ?? 0); i++)
            out.push(saved[i]);
        return out;
    }

    function isOn(event) {
        return root.off.indexOf(event) < 0;
    }

    function setOn(event, on) {
        const rest = root.off.filter(e => e !== event);
        Settings.sounds.off = on ? rest : rest.concat([event]);
    }

    // Oxygen's, when the Windows ones aren't installed.
    readonly property var free: ({
            "startup": "desktop-login-short",
            "balloon": "message-new-instant",
            "exclamation": "dialog-warning",
            "device-in": "device-added",
            "device-out": "device-removed",
            "battery-low": "dialog-warning",
            "battery-critical": "battery-low",
            "recycle": "trash-empty",
            "ding": "message-sent-instant"
        })

    function command(file) {
        return ["pw-play", "--media-role", "Notification", "--volume", String(Math.max(0, Math.min(1, Settings.sounds.volume))), Skins.has("sounds") ? Quickshell.shellDir + "/assets/sounds/" + file + ".wav" : "/usr/share/sounds/oxygen/stereo/" + root.free[file] + ".ogg"];
    }

    function play(event, file) {
        if (Settings.sounds.enabled && root.isOn(event))
            Quickshell.execDetached(root.command(file ?? root.samples[event]));
    }

    // Once a login, not once a reload: the directory is the note that it has
    // been played, and mkdir says whether it was already there.
    Component.onCompleted: {
        if (Settings.sounds.enabled && root.isOn("startup"))
            Quickshell.execDetached(["sh", "-c", 'mkdir "$XDG_RUNTIME_DIR/crackshell-hello-$HYPRLAND_INSTANCE_SIGNATURE" 2>/dev/null && exec "$@"', "sh"].concat(root.command("startup")));
    }

    // --- notifications ---------------------------------------------------

    Connections {
        target: Notifications

        function onArrived(urgent) {
            // The automounter announces a drive just after it has sounded.
            if (Notifications.silentMode || justPlugged.running || justRang.running)
                return;
            justRang.start();
            root.play("notify", urgent ? "exclamation" : "balloon");
        }
    }

    // A burst of them rings once.
    Timer {
        id: justRang
        interval: 800
    }

    // --- devices ---------------------------------------------------------

    Process {
        running: Settings.sounds.enabled && root.isOn("device")
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=usb/usb_device"]
        stdout: SplitParser {
            onRead: line => {
                const action = /^UDEV\s+\[[\d.]+\]\s+(add|remove)\s/.exec(line)?.[1];
                // A hub brings its whole family with it.
                if (!action || (justPlugged.running && justPlugged.action === action && justPlugged.fresh.running))
                    return;
                justPlugged.action = action;
                justPlugged.restart();
                justPlugged.fresh.restart();
                root.play("device", action === "add" ? "device-in" : "device-out");
            }
        }
    }

    Timer {
        id: justPlugged

        property string action: ""
        property Timer fresh: Timer {
            interval: 1000
        }

        interval: 4000
    }

    // --- battery ---------------------------------------------------------

    // 0 fine, 1 low, 2 critical; heard only on the way down.
    readonly property int batteryAlarm: !Battery.available || Battery.plugged ? 0 : Battery.percentage <= 5 ? 2 : Battery.percentage <= 12 ? 1 : 0
    property int _lastAlarm: 0

    onBatteryAlarmChanged: {
        if (root.batteryAlarm > root._lastAlarm)
            root.play("battery", root.batteryAlarm === 2 ? "battery-critical" : "battery-low");
        root._lastAlarm = root.batteryAlarm;
    }

    // --- recycle bin -----------------------------------------------------

    FolderListModel {
        id: trash

        property int before: 0

        folder: "file://" + (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/Trash/files"
        showHidden: true
        onCountChanged: settle.restart()
    }

    // The list is briefly empty whenever it's read again.
    Timer {
        id: settle
        interval: 400
        onTriggered: {
            if (trash.count === 0 && trash.before > 0)
                root.play("trash");
            trash.before = trash.count;
        }
    }

    // --- volume ----------------------------------------------------------

    Connections {
        target: Osd

        function onCurrentChanged() {
            if (Osd.current?.kind === "volume" && !Osd.current.muted)
                released.restart();
        }
    }

    // When it stops moving, as letting go of the slider did.
    Timer {
        id: released
        interval: 250
        onTriggered: root.play("volume")
    }
}
