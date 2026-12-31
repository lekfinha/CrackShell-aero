pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs.config

// What the computer does when nobody touches it, and the lock screen behind
// it all (hyprlock). This is the job hypridle does elsewhere; it isn't
// installed here, and the compositor tells the shell the same thing.
//
// It also answers logind's Lock signal — what SUPER+L and the power menu
// send — which without hypridle nobody was listening to.
//
// Times are minutes, 0 is never, one set for the charger and one for the
// battery. The window for them is modules/windows/PowerOptions.qml.
Singleton {
    id: root

    readonly property bool onBattery: Battery.available && !Battery.plugged

    function minutes(what) {
        return Settings.idle[root.onBattery ? what + "Battery" : what];
    }

    // Puts the profile picture in its frame, then hyprlock. Does nothing if
    // it is already locked.
    function lock() {
        Quickshell.execDetached([Quickshell.shellDir + "/services/scripts/lock.sh"]);
    }

    function screen(on) {
        Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "' + (on ? "enable" : "disable") + '" })']);
    }

    component Watch: IdleMonitor {
        property string what
        enabled: root.minutes(what) > 0
        timeout: Math.max(1, root.minutes(what)) * 60
        // A film playing counts as somebody being here, if they want it to.
        respectInhibitors: Settings.idle.respectVideo
    }

    // Whether it was us who turned the screen off, so that waking up — or
    // losing the monitor half way, say by unplugging — turns it back on.
    property bool _dark: false

    Watch {
        what: "screenOff"
        onIsIdleChanged: {
            if (isIdle === root._dark)
                return;
            root._dark = isIdle;
            root.screen(!isIdle);
        }
        onEnabledChanged: if (!enabled && root._dark) {
            root._dark = false;
            root.screen(true);
        }
    }

    Watch {
        what: "lock"
        onIsIdleChanged: if (isIdle)
            root.lock()
    }

    Watch {
        what: "suspend"
        onIsIdleChanged: if (isIdle)
            Power.suspend()
    }

    // With lockOnSleep, logind is asked to hold the suspend until this
    // process lets go, so the screen is already locked when it wakes.
    readonly property var _listen: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]

    Process {
        id: logind

        running: true
        command: Settings.idle.lockOnSleep ? ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=CrackShell", "--why=Lock first", ...root._listen] : root._listen
        onCommandChanged: if (running)
            running = false // comes back below, with the new one
        onExited: again.restart()

        stdout: SplitParser {
            onRead: line => {
                if (line.includes("login1.Session.Lock "))
                    root.lock();
                else if (line.includes("PrepareForSleep (true") && Settings.idle.lockOnSleep) {
                    root.lock();
                    release.restart();
                } else if (line.includes("PrepareForSleep (false"))
                    root.screen(true);
            }
        }
    }

    Timer {
        id: release
        interval: 1000
        onTriggered: logind.running = false
    }

    Timer {
        id: again
        interval: 2000
        onTriggered: logind.running = true
    }
}
