import QtQuick
import Quickshell

import qs.services

// DSEG7 Classic is a real seven-segment face, so the unlit segments
// don't have to be faked with a monospaced "88:88:88" — the ghost below
// is the same font, which means every unlit bar lands exactly under the
// lit one that may replace it.
//
// Green on black is a LED/VFD readout rather than a Casio LCD (those are
// dark digits on a greenish field). That's what was asked for, and it
// needs the glow: a lit segment on real hardware bleeds into the glass
// around it, and without that it just looks like green text on a black
// box.
Rectangle {
    id: root

    // How much of the height the digits take.
    property real fill: 0.42

    implicitWidth: ghost.implicitWidth + 12
    radius: 4
    color: "#060806"
    border.color: "#2b3a2b"
    border.width: 1

    FontLoader {
        id: segments
        source: "file://" + Quickshell.shellDir + "/assets/fonts/DSEG7Classic.ttf"
    }

    // Recessed top edge, as on a sunken display panel.
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 1
        height: 2
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    Text {
        id: ghost
        anchors.centerIn: parent
        text: "88:88:88"
        color: "#39ff6a"
        opacity: 0.09
        font.family: segments.name
        // Sized off the box rather than fixed, so this skin fills
        // the same space the flip clock does.
        font.pixelSize: Math.max(10, parent.height * root.fill)
    }

    // The glow: the same digits, blurred-ish via a larger, dimmer
    // copy sitting under the sharp one.
    Text {
        anchors.centerIn: parent
        text: lit.text
        color: "#39ff6a"
        opacity: 0.35
        font.family: ghost.font.family
        font.pixelSize: ghost.font.pixelSize
        style: Text.Outline
        styleColor: "#39ff6a"
    }

    Text {
        id: lit
        anchors.centerIn: parent
        text: Qt.formatTime(Time.dateTime, "HH:mm:ss")
        color: "#8dffab"
        font.family: ghost.font.family
        font.pixelSize: ghost.font.pixelSize
    }
}
