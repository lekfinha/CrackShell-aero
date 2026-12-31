import QtQuick
import qs.config
import qs.services

// Half-Life 2's equaliser plate, at its own coordinates. Where the original
// had SRS effects nobody can offer any more there are the things we do have:
// TruBass is the preamp, WOW the volume, the SRS switch turns the equaliser
// on, and the speaker button goes through the outputs.
Image {
    id: root

    property string art: ""
    signal visualiserRequested

    property string readout: ""

    source: root.art + "equalizer.png"
    smooth: true

    // Engraved: black with a light edge below.
    component Engraved: Text {
        color: "black"
        style: Text.Raised
        styleColor: "#adadad"
        font.family: "Arial"
        font.bold: true
        font.pixelSize: 11
        elide: Text.ElideRight
    }

    component Fader: SkinSlider {
        cap: 6
        filled: true
        wheelStep: 0.5
    }

    Repeater {
        model: Equalizer.frequencies

        Fader {
            id: band

            required property int index
            required property var modelData

            readonly property string note: (modelData >= 1000 ? modelData / 1000 + " kHz " : modelData + " Hz ") + (value > 0 ? "+" : "") + value.toFixed(1)

            x: 23 + index * 17
            y: 19
            height: 107
            vertical: true
            art: root.art + "slider-vertical"
            opacity: Equalizer.enabled ? 1 : 0.55
            min: -Equalizer.bandLimit
            max: Equalizer.bandLimit
            home: 0
            value: Equalizer.bands[index] ?? 0
            onMoved: gain => Equalizer.setBand(index, gain)
            onActiveChanged: root.readout = active ? note : ""
            onNoteChanged: if (active)
                root.readout = note
        }
    }

    // The preset's name, or the band under the mouse.
    Engraved {
        x: 49
        y: 4
        width: 109
        horizontalAlignment: Text.AlignHCenter
        text: Equalizer.failed ? Strings.tr("eq.failed") : root.readout || Strings.tr("eq.preset." + Equalizer.preset)
    }

    SkinButton {
        x: 226
        y: 5
        art: root.art + "reset"
        tip: Strings.tr("eq.reset")
        onClicked: {
            Equalizer.reset();
            Audio.setBalance(0);
        }
    }

    SkinButton {
        x: 276
        y: 5
        art: root.art + "fx"
        tip: Strings.tr("viz.title")
        onClicked: root.visualiserRequested()
    }

    SkinButton {
        x: 326
        y: 5
        art: root.art + "shuffle"
        held: Media.shuffle
        tip: Strings.tr("skin.shuffle")
        onClicked: Media.toggleShuffle()
    }

    Engraved {
        x: 237
        y: 29
        width: 103
        horizontalAlignment: Text.AlignHCenter
        text: Strings.tr("skin.balance")
    }

    Fader {
        x: 237
        y: 44
        width: 103
        cap: 10
        art: root.art + "slider-horizontal"
        enabled: Audio.canBalance
        min: -100
        max: 100
        home: 0
        wheelStep: 10
        value: Audio.balance
        onMoved: value => Audio.setBalance(value)
    }

    SkinButton {
        x: 218
        y: 78
        art: root.art + "power"
        held: Equalizer.enabled
        onClicked: Settings.equalizer.enabled = !Equalizer.enabled
    }

    Engraved {
        x: 252
        y: 80
        width: 106
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 8
        text: Strings.tr("eq.title") + ": " + Strings.tr(Equalizer.enabled ? "skin.on" : "skin.off")
    }

    SkinButton {
        x: 218
        y: 109
        art: root.art + "speaker"
        tip: Strings.tr("media.output")
        onClicked: Audio.nextSink()
    }

    Engraved {
        x: 252
        y: 112
        width: 106
        text: Audio.sink?.description ?? ""
    }

    Engraved {
        x: 8
        y: 138
        width: 54
        horizontalAlignment: Text.AlignRight
        text: Strings.tr("eq.preamp")
    }

    Fader {
        x: 65
        y: 139
        width: 99
        cap: 10
        art: root.art + "slider-low"
        opacity: Equalizer.enabled ? 1 : 0.55
        min: -Equalizer.preampLimit
        max: Equalizer.preampLimit
        home: 0
        value: Equalizer.preamp
        onMoved: gain => Equalizer.setPreamp(gain)
    }

    Engraved {
        x: 190
        y: 138
        width: 64
        horizontalAlignment: Text.AlignRight
        text: Strings.tr("media.volume")
    }

    Fader {
        x: 258
        y: 139
        width: 99
        cap: 10
        art: root.art + "slider-low"
        wheelStep: 2
        value: Audio.volume
        onMoved: value => Audio.setVolume(value)
    }
}
