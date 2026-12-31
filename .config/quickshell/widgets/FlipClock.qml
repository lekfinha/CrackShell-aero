import QtQuick

import qs.config
import qs.services

// FlipClock
// ---------
// The split-flap clock from the Win7 "Flip Down Clock" gadget: three black
// housings (hours, minutes, seconds), each holding two digits, each digit
// drawn as two 64x64 bitmaps stacked at the seam.
//
// The art ships as up-/down- halves rather than whole digits precisely so
// the halves can move independently, which is the only reason this is a
// separate skin from the seven-segment readout — take the animation away
// and it's just a picture of a flip clock.
//
// Only the tens digits are ever 0-5 (hours cap at 2), which is why the
// "left" art stops at 5 while "right" runs 0-9.
Item {
    id: root

    readonly property date now: Time.dateTime

    // Native size of back.png, and the coordinate space every offset below
    // is written in. One scale factor maps the whole thing to the size the
    // panel actually gives us.
    readonly property int artWidth: 411
    readonly property int artHeight: 133
    readonly property real aspect: artWidth / artHeight

    implicitWidth: artWidth
    implicitHeight: artHeight

    // One digit: the top half swaps instantly, the bottom half drops into
    // place over the outgoing one. That's the half-flip the CSS clocks use —
    // a full two-phase flip needs the old top half to fall as well, and at
    // this size nobody can tell the difference.
    component FlipDigit: Item {
        id: digit

        // "left" or "right" — which of the two slots in a housing this is.
        // The art differs: the outer corners are rounded, the inner ones
        // aren't, so the pair reads as one card.
        required property string side
        required property int value

        // Deliberately not bound to `value`: a binding would follow it
        // instantly and the outgoing half would always already show the new
        // digit. ScriptAction below assigns it once the new face has landed.
        property int previous: 0

        onValueChanged: {
            drop.stop();
            drop.start();
        }

        Image {
            anchors.top: parent.top
            width: parent.width
            height: parent.height / 2
            source: Skins.flipClockDir + "up-" + digit.side + "/" + digit.value + ".png"
            sourceSize.width: 128
            smooth: true
            mipmap: true
            asynchronous: true
        }

        // The outgoing bottom half, still showing while the new one falls.
        Image {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height / 2
            source: Skins.flipClockDir + "down-" + digit.side + "/" + digit.previous + ".png"
            sourceSize.width: 128
            smooth: true
            mipmap: true
            asynchronous: true
        }

        Image {
            id: incoming

            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height / 2
            source: Skins.flipClockDir + "down-" + digit.side + "/" + digit.value + ".png"
            sourceSize.width: 128
            smooth: true
            mipmap: true
            asynchronous: true

            // Hinged on its own top edge, so it swings down from edge-on
            // exactly where the seam is.
            transform: Rotation {
                id: hinge
                origin.x: incoming.width / 2
                origin.y: 0
                axis {
                    x: 1
                    y: 0
                    z: 0
                }
                angle: 0
            }
        }

        SequentialAnimation {
            id: drop

            NumberAnimation {
                target: hinge
                property: "angle"
                from: -90
                to: 0
                duration: 220
                easing.type: Easing.OutQuad
            }

            // Only now is the new face fully down, so this is when the
            // outgoing half underneath can be retired.
            ScriptAction {
                script: digit.previous = digit.value
            }
        }
    }

    // A housing: two digits over one of back.png's three slots.
    component FlipPair: Item {
        id: pair

        required property int value

        FlipDigit {
            side: "left"
            x: 1
            y: 2
            width: 64
            height: 128
            value: Math.floor(pair.value / 10)
        }

        FlipDigit {
            side: "right"
            x: 65
            y: 2
            width: 64
            height: 128
            value: pair.value % 10
        }
    }

    Item {
        id: art

        anchors.centerIn: parent

        width: root.artWidth
        height: root.artHeight
        scale: Math.min(parent.width / root.artWidth, parent.height / root.artHeight)

        Image {
            anchors.fill: parent
            source: Skins.flipClockDir + "back.png"
            sourceSize.width: 822
            smooth: true
            mipmap: true
            asynchronous: true
        }

        // Housing origins, measured off back.png's alpha.
        FlipPair {
            x: 0
            width: 130
            height: parent.height
            value: root.now.getHours()
        }

        FlipPair {
            x: 141
            width: 130
            height: parent.height
            value: root.now.getMinutes()
        }

        FlipPair {
            x: 281
            width: 130
            height: parent.height
            value: root.now.getSeconds()
        }
    }
}
