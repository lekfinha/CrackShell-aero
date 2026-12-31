import QtQuick
import qs.config
import qs.services
import "nfs.js" as Nfs

// Need for Speed's equaliser plate, at its own coordinates. As in Half-Life
// 2, by the same people, the SRS effects are now things we do have: TruBass
// is the preamp and WOW the volume.
Image {
    id: root

    property string art: ""
    signal visualiserRequested

    property string readout: ""

    source: root.art + "equalizer.png"
    smooth: true

    component Label: Text {
        color: "#d1d1d1"
        font.family: "Verdana"
        font.bold: true
        font.pixelSize: 8
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 6
        elide: Text.ElideRight
    }

    component Fader: SkinSlider {
        property string label: ""

        x: 200
        width: 70
        height: 17
        art: root.art + "slider-horizontal"

        Label {
            x: -52
            width: 48
            height: 17
            horizontalAlignment: Text.AlignRight
            verticalAlignment: Text.AlignVCenter
            text: parent.label
        }
    }

    Repeater {
        model: Equalizer.frequencies

        SkinSlider {
            id: band

            required property int index
            required property var modelData

            readonly property string note: (modelData >= 1000 ? modelData / 1000 + " kHz " : modelData + " Hz ") + (value > 0 ? "+" : "") + value.toFixed(1)

            x: 14 + index * 12.65
            y: 19
            // They overlap by a few pixels; the thumbs don't.
            width: 16
            height: 72
            vertical: true
            art: root.art + "slider-vertical"
            opacity: Equalizer.enabled ? 1 : 0.55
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

    SkinButton {
        x: 7
        y: 107
        art: root.art + "preset-previous"
        tip: Strings.tr("eq.previous")
        onClicked: Equalizer.stepPreset(-1)
    }

    Label {
        x: 34
        y: 107
        width: 96
        height: 18
        color: "#f8f8f8"
        font.pixelSize: 10
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: Equalizer.failed ? Strings.tr("eq.failed") : root.readout || Strings.tr("eq.preset." + Equalizer.preset)
    }

    SkinButton {
        x: 134
        y: 107
        art: root.art + "preset-next"
        tip: Strings.tr("eq.next")
        onClicked: Equalizer.stepPreset(1)
    }

    Fader {
        y: 11
        label: Strings.tr("skin.balance")
        enabled: Audio.canBalance
        min: -100
        max: 100
        home: 0
        wheelStep: 10
        value: Audio.balance
        onMoved: value => Audio.setBalance(value)
    }

    Fader {
        y: 30
        label: Strings.tr("eq.preamp")
        opacity: Equalizer.enabled ? 1 : 0.55
        min: -Equalizer.preampLimit
        max: Equalizer.preampLimit
        home: 0
        wheelStep: 0.5
        value: Equalizer.preamp
        onMoved: gain => Equalizer.setPreamp(gain)
    }

    Fader {
        y: 47
        label: Strings.tr("media.volume")
        value: Audio.volume
        onMoved: value => Audio.setVolume(value)
    }

    SkinButtonGroup {
        x: 154
        y: 67
        art: root.art + "eq-set"
        map: Nfs.groups["eq-set"]
        tips: [Strings.tr("media.output"), Strings.tr("eq.title") + ": " + Strings.tr(Equalizer.enabled ? "skin.on" : "skin.off"), Strings.tr("skin.shuffle"), Strings.tr("viz.title")]
        held: [Equalizer.enabled ? 1 : -1, Media.shuffle ? 2 : -1]
        onActivated: index => [Audio.nextSink, () => Settings.equalizer.enabled = !Equalizer.enabled, Media.toggleShuffle, root.visualiserRequested][index]()
    }

    Label {
        x: 192
        y: 69
        width: 78
        height: 17
        verticalAlignment: Text.AlignVCenter
        text: Audio.sink?.description ?? ""
    }
}
