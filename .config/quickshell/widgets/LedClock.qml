import QtQuick
import Quickshell

import qs.config
import qs.services

// DSEG7 Classic is a real seven-segment face, so the unlit segments
// don't have to be faked with a monospaced "88:88:88" — the ghost below
// is the same font, which means every unlit bar lands exactly under the
// lit one that may replace it.
//
// Bright on black is a LED/VFD readout rather than a Casio LCD (those are
// dark digits on a greenish field). That's what was asked for, and it
// needs the glow: a lit segment on real hardware bleeds into the glass
// around it, and without that it just looks like green text on a black
// box.
Rectangle {
    id: root

    // How much of the height the digits take.
    property real fill: 0.42

    // "green", "wallpaper" (matugen's colour) or "contrast" (the opposite one).
    property string tint: "green"

    readonly property color base: tint === "green" ? "#39ff6a" : Colors.md3.primary
    // Grey has no hue (-1); then the digits come out white.
    readonly property real hue: base.hslHue < 0 ? 0 : (base.hslHue + (tint === "contrast" ? 0.5 : 0)) % 1
    // Primary is a pastel: pushed up, so it glows like a LED.
    readonly property real saturation: Math.min(1, base.hslSaturation * 1.6)
    readonly property color glow: Qt.hsla(hue, saturation, 0.61, 1)

    implicitWidth: ghost.implicitWidth + 12
    radius: 4
    color: "#060806"
    border.color: Qt.hsla(hue, saturation * 0.15, 0.2, 1)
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
        color: root.glow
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
        color: root.glow
        opacity: 0.35
        font.family: ghost.font.family
        font.pixelSize: ghost.font.pixelSize
        style: Text.Outline
        styleColor: root.glow
    }

    Text {
        id: lit
        anchors.centerIn: parent
        text: Qt.formatTime(Time.dateTime, "HH:mm:ss")
        color: Qt.hsla(root.hue, root.saturation, 0.78, 1)
        font.family: ghost.font.family
        font.pixelSize: ghost.font.pixelSize
    }
}
