pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config
import "tablet.js" as Map

// The drawing tablet: which part of it goes to which part of the screen, and
// what its own buttons press.
//
// The mapping is Hyprland's (input.tablet), set live and written to
// hypr/config/tablet-generated.lua, which input.lua loads on every re-parse —
// so it survives matugen's reloads and unplugging, without anything running.
// The buttons do need something running: services/tablet.py, only while one
// of them has a job.
Singleton {
    id: root

    // What is plugged in, or null. Kept in the config too, so the window has
    // a tablet to draw when it isn't.
    property var device: null
    readonly property var model: device ?? Settings.tablet.device ?? ({
            name: "Wacom Intuos S",
            width: 152,
            height: 95,
            buttons: [256, 257, 258, 259]
        })

    readonly property var map: Object.assign({
        output: "",
        area: Map.full(),
        region: Map.full(),
        leftHanded: false,
        relative: false
    }, Settings.tablet.map)

    // The monitor the region is cut from, or the box around all of them.
    function screenFor(output) {
        const all = Quickshell.screens;
        const one = all.find(s => s.name === output);
        if (one)
            return {
                x: one.x,
                y: one.y,
                width: one.width,
                height: one.height
            };
        const x = Math.min(...all.map(s => s.x)), y = Math.min(...all.map(s => s.y));
        return {
            x: x,
            y: y,
            width: Math.max(...all.map(s => s.x + s.width)) - x,
            height: Math.max(...all.map(s => s.y + s.height)) - y
        };
    }

    readonly property string path: Quickshell.env("HOME") + "/.config/hypr/config/tablet-generated.lua"

    // Same way Displays does it: Hyprland's own Lua applies it and writes it.
    function set(changes) {
        const next = Object.assign({}, root.map, changes);
        Settings.tablet.map = next;
        const line = Map.lua(next, root.model, root.screenFor(next.output));
        Quickshell.execDetached(["hyprctl", "eval", line + '\nlocal file = io.open("' + root.path + '", "w")\nfile:write([==[\n-- Written by the shell (services/Tablet.qml). Edits here are lost.\n' + line + "\n]==])\nfile:close()"]);
    }

    // The region is written in pixels, so another monitor means another sum.
    Connections {
        target: Quickshell
        enabled: Settings.tablet.map.area !== undefined
        function onScreensChanged() {
            root.set({});
        }
    }

    // --- profiles ---------------------------------------------------------
    // [{ name, map, buttons }]; saving over a name replaces it.

    function saveProfile(name) {
        root.removeProfile(name);
        Settings.tablet.profiles = [...Array.from(Settings.tablet.profiles), {
                name: name,
                map: root.map,
                buttons: root.model.buttons.map((_, i) => root.buttonAction(i))
            }];
    }

    function removeProfile(name) {
        Settings.tablet.profiles = Array.from(Settings.tablet.profiles).filter(p => p.name !== name);
    }

    function useProfile(profile) {
        root.set(profile.map);
        Settings.tablet.buttons = profile.buttons;
    }

    // --- the buttons ------------------------------------------------------

    // id -> [modifiers, key], as Hyprland names them.
    readonly property var actions: ({
            none: null,
            undo: ["CTRL", "z"],
            redo: ["CTRL SHIFT", "z"],
            smaller: ["", "bracketleft"],
            bigger: ["", "bracketright"],
            eraser: ["", "e"],
            pan: ["", "space"],
            ctrl: ["", "Control_L"],
            shift: ["", "Shift_L"],
            alt: ["", "Alt_L"],
            escape: ["", "Escape"],
            osuZ: ["", "z"],
            osuX: ["", "x"]
        })

    function buttonAction(index) {
        const id = Settings.tablet.buttons[index];
        return root.actions[id] ? id : "none";
    }

    function setButton(index, id) {
        const next = root.model.buttons.map((_, i) => root.buttonAction(i));
        next[index] = id;
        Settings.tablet.buttons = next;
    }

    readonly property var _pressed: {
        const out = {};
        root.model.buttons.forEach((code, i) => {
            const action = root.actions[root.buttonAction(i)];
            if (action)
                out[code] = action;
        });
        return JSON.stringify(out);
    }

    readonly property string _script: Quickshell.shellDir + "/services/tablet.py"

    Process {
        id: listener
        running: root._pressed !== "{}"
        command: ["python3", root._script, "listen", root._pressed]
        // A change of buttons needs a new one: stop here, `running` below.
        onCommandChanged: if (running) {
            running = false;
            again.restart();
        }
    }

    Timer {
        id: again
        interval: 300
        onTriggered: listener.running = Qt.binding(() => root._pressed !== "{}")
    }

    // --- finding it -------------------------------------------------------

    function refresh() {
        probe.running = true;
    }

    Process {
        id: probe
        command: ["python3", root._script, "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                let found = null;
                try {
                    found = JSON.parse(text);
                } catch (e) {}
                root.device = found;
                if (found)
                    Settings.tablet.device = found;
            }
        }
    }
}
