import QtQuick
import Quickshell

import qs.config

// Odometer
// --------
// A mechanical rolling counter — digit drums turning behind a window — for
// a reading that deserves to look like mileage rather than a percentage.
//
// The art is one vertical strip per drum, and a drum is just that strip
// scrolled behind a clipped window. The strip runs
//
//     5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4
//
// twenty cells for ten digits: two full turns, so the drum can always take
// the short way round. A drum settled on any digit is at most five places
// from any other, and five places either side of 0-9 is exactly what those
// twenty cells cover — digit N sits at cell N+5. A twelve-cell strip with
// one spare at each end looks sufficient and isn't: a jump of five from 0
// to 6 resolves to position -4, three cells past the end, and renders
// blank. checks/odometer-roll.js is that bug.
//
// After a roll lands, the position is renormalised into 0-9 with the
// animation suppressed, so the next turn starts from the right place
// without a visible jump.
Item {
    id: root

    // What's on the dials, as a whole number. Anything wider than `places`
    // shows its last `places` digits, the way a real odometer rolls over.
    property int value: 0
    property int places: 3

    // Native cell size of the drum art.
    readonly property real cellAspect: 90 / 120

    // drums.png, not strip.png: Qt caches decoded images by URL, so when the
    // strip was rebuilt from twelve cells to twenty under the same name the
    // shell kept painting the old decode and every drum sat between two
    // digits. Renaming the file was the fix, and is why the asset isn't
    // called what the script that builds it calls a strip.
    readonly property string strip: "file://" + Quickshell.shellDir + "/assets/icons/odometer/drums.png"
    readonly property int stripCells: 20

    // Drawn over the drums: the housing's shadow, which is what sells them
    // as cylinders rather than as sliding cards.
    property color shadeColor: "#000000"

    implicitWidth: places * (implicitHeight * cellAspect) + (places - 1) * spacing
    implicitHeight: 40

    property real spacing: 1

    function digitAt(place) {
        return Math.floor(Math.abs(root.value) / Math.pow(10, place)) % 10;
    }

    component Drum: Item {
        id: drum

        required property int digit

        clip: true

        // Where the strip sits, in cells, with 0 meaning the digit zero.
        // Animated, so this is what actually turns.
        property real position: drum.digit

        // Picks whichever representation of the new digit is nearest the
        // current one, so the drum never turns more than five places and
        // 9 to 0 keeps going forward instead of unwinding.
        onDigitChanged: {
            let target = drum.digit;
            if (target < drum.position - 5)
                target += 10;
            else if (target > drum.position + 5)
                target -= 10;
            drum.position = target;
        }

        Behavior on position {
            id: roll

            enabled: true

            NumberAnimation {
                duration: 420
                easing.type: Easing.OutCubic
            }
        }

        // Brings an overshot position back into range once the roll has
        // landed, without animating — otherwise the drum would visibly
        // unwind the ten cells it just travelled.
        Timer {
            id: settle

            interval: 500
            running: drum.position < 0 || drum.position > 9

            onTriggered: {
                roll.enabled = false;
                drum.position = ((drum.position % 10) + 10) % 10;
                roll.enabled = true;
            }
        }

        Image {
            source: root.strip
            width: parent.width
            height: parent.height * root.stripCells
            // The strip opens five cells before zero, so digit N is at
            // cell N+5 and a position of -5 or 14 is still on it.
            y: -(drum.position + 5) * parent.height
            sourceSize.width: 180
            smooth: true
            asynchronous: true
        }

        // The cylinder falling away at top and bottom.
        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Qt.rgba(0, 0, 0, 0.55)
                }
                GradientStop {
                    position: 0.35
                    color: "transparent"
                }
                GradientStop {
                    position: 0.65
                    color: "transparent"
                }
                GradientStop {
                    position: 1.0
                    color: Qt.rgba(0, 0, 0, 0.55)
                }
            }
        }
    }

    Row {
        anchors.fill: parent
        spacing: root.spacing

        Repeater {
            // Most significant on the left, so the places count down.
            model: root.places

            Drum {
                required property int index

                width: (root.width - (root.places - 1) * root.spacing) / root.places
                height: root.height
                digit: root.digitAt(root.places - 1 - index)
            }
        }
    }
}
