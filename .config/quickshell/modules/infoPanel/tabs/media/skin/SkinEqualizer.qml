import QtQuick
import qs.config
import qs.services

// The equaliser as Headspace lays it out, for any skin with a pane about 170
// wide: three horizontal sliders over ten bands. The original had two up
// there, balance and volume; the preamp is ours, so the three share the width.
//
// `art` is the skin's folder, with a slider-horizontal and a slider-vertical
// in it. The bands take whatever height is left.
Item {
    id: root

    property string art: ""

    property color ink: "#77CE07"
    property color linkColor: "#DDDDDD"
    property color linkHoverColor: "white"

    // What the slider under the mouse is, for the line at the bottom.
    property string readout: ""

    function _db(gain) {
        return (gain > 0 ? "+" : "") + Math.round(gain * 10) / 10 + " dB";
    }

    component Caption: Text {
        color: root.ink
        font.family: "Verdana"
        font.pixelSize: 8
    }

    component Knob: SkinSlider {
        id: knob

        property string label: ""

        y: 11
        width: 47
        art: root.art + "slider-horizontal"

        Caption {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 11
            text: knob.label
        }
    }

    component TextButton: Caption {
        id: link
        signal clicked

        y: root.height - 14
        color: linkArea.containsMouse ? root.linkHoverColor : root.linkColor
        font.underline: true

        MouseArea {
            id: linkArea
            anchors.fill: parent
            anchors.margins: -3
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: link.clicked()
        }
    }

    Knob {
        x: 10
        label: Strings.tr("skin.balance")
        min: -100
        max: 100
        home: 0
        enabled: Audio.canBalance
        opacity: enabled ? 1 : 0.4
        value: Audio.balance
        onMoved: value => Audio.setBalance(value)
        onActiveChanged: if (!active)
            root.readout = ""
    }

    Knob {
        x: 62
        label: Strings.tr("media.volume")
        value: Audio.volume
        onMoved: value => Audio.setVolume(value)
    }

    Knob {
        x: 114
        label: Strings.tr("eq.preamp")
        min: -Equalizer.preampLimit
        max: Equalizer.preampLimit
        home: 0
        wheelStep: 0.5
        opacity: Equalizer.enabled ? 1 : 0.5
        value: Equalizer.preamp
        onMoved: gain => Equalizer.setPreamp(gain)
    }

    Repeater {
        id: bands
        model: Equalizer.frequencies

        SkinSlider {
            id: band

            required property int index
            required property var modelData

            readonly property string note: (modelData >= 1000 ? modelData / 1000 + "k" : modelData) + " Hz  " + root._db(value)

            x: 11 + index * 15
            y: 44
            height: root.height - 64
            art: root.art + "slider-vertical"
            vertical: true
            opacity: Equalizer.enabled ? 1 : 0.5
            min: -Equalizer.bandLimit
            max: Equalizer.bandLimit
            home: 0
            wheelStep: 0.5
            value: Equalizer.bands[index] ?? 0
            onMoved: gain => Equalizer.setBand(index, gain)
            onActiveChanged: root.readout = active ? note : ""
            onNoteChanged: if (active)
                root.readout = note
        }
    }

    // The original only had "reset": its equaliser was never off.
    TextButton {
        x: 11
        text: Strings.tr(Equalizer.enabled ? "skin.on" : "skin.off")
        onClicked: Settings.equalizer.enabled = !Equalizer.enabled
    }

    Caption {
        y: root.height - 14
        anchors.horizontalCenter: parent.horizontalCenter
        text: Equalizer.failed ? Strings.tr("eq.failed") : root.readout
    }

    TextButton {
        anchors.right: parent.right
        anchors.rightMargin: 9
        text: Strings.tr("skin.reset")
        onClicked: Equalizer.reset()
    }
}
