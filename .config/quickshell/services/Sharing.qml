pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Whether the screen, or a window, is being shared: a meeting, OBS, anything
// that goes through the portal. While it is, notifications keep quiet, and
// should they be turned back on only this side of the screen sees them.
//
// The portal offers its picture as a PipeWire node that lasts exactly as long
// as the sharing does. Hyprland's own `screencast` event won't do: the
// shell's window thumbnails and every screenshot set it off too.
Singleton {
    id: root

    readonly property bool active: Pipewire.nodes.values.some(node => node.name === "xdg-desktop-portal-hyprland")

    // Turned on from here, so it's ours to turn off again.
    property bool _silenced: false
    property bool _was: false

    onActiveChanged: settle.restart()

    Connections {
        target: Notifications

        function onSilentModeChanged() {
            if (!Notifications.silentMode)
                root._silenced = false;
        }
    }

    // The node can blink while a stream is being set up. Runs at start too,
    // in case the last shell went away in the middle of a meeting.
    Timer {
        id: settle
        interval: 400
        running: true
        onTriggered: {
            if (root.active && !root._was && !Notifications.silentMode) {
                Notifications.silentMode = true;
                root._silenced = true;
            } else if (!root.active && root._silenced) {
                Notifications.silentMode = false;
            }
            root._was = root.active;
            root._hide(root.active);
        }
    }

    // Now, and through the file for when Hyprland reads its rules again
    // (config/rules.lua), which every new wallpaper makes it do. Always on
    // would leave a black hole in the user's own screenshots.
    function _hide(on) {
        const rule = 'hl.layer_rule({ name = "private-when-sharing", match = { namespace = "^quickshell-private$" }, no_screen_share = ' + on + ' })';
        Quickshell.execDetached(["sh", "-c", 'f="$XDG_RUNTIME_DIR/crackshell-sharing"; if [ "$1" = true ]; then : > "$f"; else rm -f "$f"; fi; hyprctl eval "$2"', "sh", String(on), rule]);
    }
}
