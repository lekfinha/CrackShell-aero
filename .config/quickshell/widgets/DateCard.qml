import QtQuick

import qs.config

// DateCard
// --------
// Today's date as the Windows 7 calendar gadget drew it: a spiral-bound pad
// with a patterned page, the weekday small on top, the day number large in
// the middle and month plus year along the bottom.
//
// This replaces the four plain labels that used to bracket the analog clock
// (weekday + day above it, month + year below). Same four values, but as one
// object instead of text stacked around a picture — which is also what gave
// the clock its height back.
//
// The art is one finished 130x141 bitmap per skin, rings included, so a skin
// is a directory and nothing here knows which one is on. Click to cycle.
Item {
    id: root

    property date date: new Date()

    // The card art's native size. Everything below is a fraction of `height`
    // so the whole thing scales as one piece, and the aspect is pinned to the
    // bitmap's — a stretched notepad reads as a mistake immediately.
    readonly property real aspect: 130 / 141

    implicitWidth: 130
    implicitHeight: 141

    // Shared by the three labels: white over a busy page (flowers, tartan)
    // needs the shadow, or the thin strokes disappear into the pattern
    // wherever it happens to be light.
    component PageText: Item {
        property alias text: front.text
        property alias pixelSize: front.font.pixelSize
        property alias bold: front.font.bold

        implicitWidth: front.implicitWidth
        implicitHeight: front.implicitHeight

        Text {
            text: front.text
            font: front.font
            color: Qt.rgba(0, 0, 0, 0.55)
            x: 1
            y: 1
        }

        Text {
            id: front
            color: "white"
        }
    }

    Item {
        id: card

        anchors.centerIn: parent
        height: Math.min(parent.height, parent.width / root.aspect)
        width: height * root.aspect

        GlassPane {
            anchors.fill: parent
            anchors.margins: 6
            visible: Skins.dateCard === "plain"
            radius: 8
            border.width: 1
            border.color: Aero.glassRim
            tint: Colors.md3.primary_container
            glassOpacity: 0.85
        }

        Image {
            anchors.fill: parent
            source: Skins.dateCard === "plain" ? "" : Skins.dateCardDir + "card.png"
            // Native art is 130px wide; ask for more so it stays sharp when
            // the panel gives the card more room than that.
            sourceSize.width: 400
            smooth: true
            asynchronous: true
        }

        // Offsets are read off the gadget's own 130x141 preview art, as
        // fractions so they survive scaling.
        PageText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.17
            text: root.date.toLocaleDateString(Strings.locale, "dddd")
            pixelSize: parent.height * 0.095
            bold: true
        }

        PageText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.27
            text: root.date.getDate()
            pixelSize: parent.height * 0.37
        }

        PageText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.76
            text: root.date.toLocaleDateString(Strings.locale, "MMMM yyyy")
            pixelSize: parent.height * 0.08
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Skins.cycle("dateCard")
        }
    }
}
