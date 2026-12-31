import QtQuick
import Quickshell.Wayland
import qs.services

// The live picture of the engine's window, cropped to cover whatever box it
// is given. Used by the media tab's card and by the full-screen view.
//
// Hyprland fails a capture now and then — reliably so in the first moment
// after the engine's window maps — and Quickshell answers a single failed
// frame by ending the recording for good. The view then stays empty for as
// long as captureSource doesn't change, with the engine running fine behind
// it. So while there's a window and no picture, ask again.
Item {
    id: root

    // Drops the source rather than hiding: a live capture keeps pulling
    // frames whether or not anyone can see them, and two captures of one
    // window halve the frame rate of both.
    property bool active: true

    property bool _reset: false

    clip: true

    ScreencopyView {
        id: view
        anchors.centerIn: parent
        width: Math.max(parent.width, parent.height * Visualizer.aspect)
        height: Math.max(parent.height, parent.width / Visualizer.aspect)
        captureSource: root.active && !root._reset ? Visualizer.captureSource : null
        live: root.active
    }

    Timer {
        running: root.active && Visualizer.available && !view.hasContent
        interval: 700
        repeat: true
        onTriggered: {
            root._reset = true;
            root._reset = false;
        }
    }
}
