import QtQuick

import qs.config
import qs.widgets

// DigitalClock
// ------------
// The digital readout, in one of two skins — click to cycle:
//
//   dseg7      seven-segment LED, drawn with the DSEG7 Classic font
//   flip-down  split-flap, drawn with the Flip Down Clock gadget's bitmaps
//
// Both are given the same box and fill it the same way, so switching skins
// doesn't change the module's size. The flip art keeps its own aspect inside
// that box; the LED's type scales to it.
Item {
    id: root

    // The flip clock's art is 411x133, and the LED panel follows it so the
    // two stay interchangeable.
    readonly property real aspect: 411 / 133

    Item {
        id: readout

        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height * root.aspect)
        height: width / root.aspect

        Loader {
            anchors.fill: parent
            sourceComponent: Skins.digitalClock === "flip-down" ? flipDown : segmented
        }

        MouseArea {
            anchors.fill: parent
            // Over the Loader's content, which has no mouse areas of its own
            // — the flip clock and the LED panel are both just pictures.
            onClicked: Skins.cycle("digitalClock")
        }
    }

    Component {
        id: flipDown

        FlipClock {}
    }

    Component {
        id: segmented

        LedClock {}
    }
}
