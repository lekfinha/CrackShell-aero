import QtQuick

import qs.config
import qs.services

// AnalogClock
// -----------
// A skeuomorphic analog face: five PNGs under assets/icons/clock/<skin>/ —
// face, three hands, glass dome — every one of them square and centred on
// its own canvas, so they just stack and rotate about the middle. No pivot
// maths. (The Aero xClocks ship their hands as 13x129 strips; they were
// padded onto a 130x130 canvas at extraction time to meet that contract.)
//
// Click to cycle the skin; see Skins.qml for the list.
Item {
    id: root

    readonly property date now: Time.dateTime

    Item {
        id: dial

        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width

        // Hands step in whole seconds like a quartz movement, so there's no
        // Behavior on rotation: an animated one would also unwind the long
        // way round once every revolution.
        //
        // Five spelled-out Images rather than a Repeater over a list of
        // {file, angle}: that model is rebuilt every time the second
        // changes, and a new model array makes Repeater throw away and
        // re-create all five delegates — so the face would reload once a
        // second to animate a hand.
        PlainClock {
            anchors.fill: parent
            visible: Skins.analogClock === "plain"
            now: root.now
        }

        Image {
            anchors.fill: parent
            source: Skins.analogClock === "plain" ? "" : Skins.analogClockDir + "face.png"
            sourceSize.width: 400
            smooth: true
            asynchronous: true
        }

        Image {
            anchors.fill: parent
            source: Skins.analogClock === "plain" ? "" : Skins.analogClockDir + "hand-hour.png"
            sourceSize.width: 400
            smooth: true
            asynchronous: true
            rotation: (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30
        }

        Image {
            anchors.fill: parent
            source: Skins.analogClock === "plain" ? "" : Skins.analogClockDir + "hand-minute.png"
            sourceSize.width: 400
            smooth: true
            asynchronous: true
            rotation: (root.now.getMinutes() + root.now.getSeconds() / 60) * 6
        }

        Image {
            anchors.fill: parent
            source: Skins.analogClock === "plain" ? "" : Skins.analogClockDir + "hand-second.png"
            sourceSize.width: 400
            smooth: true
            asynchronous: true
            rotation: root.now.getSeconds() * 6
        }

        // Dome reflection, over everything — it's what makes the face read
        // as glass rather than as a printed dial.
        Image {
            anchors.fill: parent
            source: Skins.analogClock === "plain" ? "" : Skins.analogClockDir + "glass.png"
            sourceSize.width: 400
            smooth: true
            asynchronous: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Skins.cycle("analogClock")
        }
    }
}
