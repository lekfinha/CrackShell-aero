import QtQuick
import qs.config
import qs.services
import qs.widgets

// Preamp and ten bands, after PowerAmp's. Double-click a slider to put it
// back at 0; the wheel moves it half a dB at a time.
AnchoredPopup {
    id: root

    panelColor: MediaColors.md3.surface
    panelBorderColor: MediaColors.md3.outline_variant

    function _hz(frequency) {
        return frequency >= 1000 ? frequency / 1000 + "k" : String(frequency);
    }

    function _db(gain) {
        return (gain > 0 ? "+" : "") + (Math.round(gain * 10) / 10);
    }

    component Fader: Column {
        id: fader

        property string label: ""
        property real gain: 0
        property int limit: 15
        signal moved(real gain)

        width: 34
        spacing: 6

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root._db(fader.gain)
            color: MediaColors.md3.on_surface_variant
            font.pixelSize: 10
        }

        Item {
            width: parent.width
            height: slider.implicitHeight

            // Where 0 dB is.
            Rectangle {
                anchors.centerIn: parent
                width: 18
                height: 1
                color: MediaColors.md3.outline
            }

            VerticalSlider {
                id: slider
                anchors.horizontalCenter: parent.horizontalCenter
                min: -fader.limit
                max: fader.limit
                length: 140
                fillColor: MediaColors.md3.primary
                trackColor: MediaColors.md3.surface_container_highest
                onMoved: value => fader.moved(value)
                onDoubleClicked: fader.moved(0)
            }

            // See VerticalSlider for why this isn't a plain binding.
            Binding {
                target: slider
                property: "value"
                value: fader.gain
                when: !slider.dragging
            }

            WheelHandler {
                onWheel: event => fader.moved(Math.max(-fader.limit, Math.min(fader.limit, fader.gain + (event.angleDelta.y > 0 ? 0.5 : -0.5))))
            }
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: fader.label
            color: MediaColors.md3.on_surface
            font.pixelSize: 11
        }
    }

    Column {
        id: content

        readonly property real innerWidth: faders.implicitWidth

        padding: 14
        spacing: 12

        Item {
            width: content.innerWidth
            height: 20

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Strings.tr("eq.title")
                font.bold: true
                font.pixelSize: 13
                color: MediaColors.md3.on_surface
            }

            Text {
                anchors.right: power.left
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: Strings.tr("eq.reset")
                font.pixelSize: 12
                font.underline: resetArea.containsMouse
                color: MediaColors.md3.on_surface_variant

                MouseArea {
                    id: resetArea
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Equalizer.reset()
                }
            }

            Gloss {
                id: power

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 18
                radius: 9
                color: Equalizer.enabled ? MediaColors.md3.primary : MediaColors.md3.surface_container_highest

                Gloss {
                    width: 14
                    height: 14
                    radius: 7
                    y: 2
                    x: Equalizer.enabled ? parent.width - width - 2 : 2
                    color: Equalizer.enabled ? MediaColors.md3.on_primary : MediaColors.md3.on_surface_variant

                    Behavior on x {
                        NumberAnimation {
                            duration: 140
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.equalizer.enabled = !Equalizer.enabled
                }
            }
        }

        Row {
            id: faders
            opacity: Equalizer.enabled ? 1 : 0.5

            Fader {
                width: 46
                label: Strings.tr("eq.preamp")
                limit: Equalizer.preampLimit
                gain: Equalizer.preamp
                onMoved: gain => Equalizer.setPreamp(gain)
            }

            Repeater {
                model: Equalizer.frequencies

                Fader {
                    required property int index
                    required property var modelData

                    label: root._hz(modelData)
                    limit: Equalizer.bandLimit
                    gain: Equalizer.bands[index] ?? 0
                    onMoved: gain => Equalizer.setBand(index, gain)
                }
            }
        }

        Item {
            width: content.innerWidth
            height: knobs.implicitHeight
            opacity: faders.opacity

            Row {
                id: knobs
                spacing: 12

                Knob {
                    label: Strings.tr("eq.preset.bass")
                    limit: Equalizer.toneLimit
                    value: Equalizer.bass
                    onMoved: gain => Equalizer.setTone("bass", gain)
                }
                Knob {
                    label: Strings.tr("eq.preset.treble")
                    limit: Equalizer.toneLimit
                    value: Equalizer.treble
                    onMoved: gain => Equalizer.setTone("treble", gain)
                }
            }

            Gloss {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 150
                height: 34
                radius: 6
                color: MediaColors.md3.surface_container_high
                border.width: 1
                border.color: MediaColors.md3.outline_variant

                Text {
                    anchors.centerIn: parent
                    text: Strings.tr("eq.preset." + Equalizer.preset)
                    font.pixelSize: 12
                    color: MediaColors.md3.on_surface
                }
                PanelIconButton {
                    anchors.left: parent.left
                    anchors.leftMargin: 3
                    anchors.verticalCenter: parent.verticalCenter
                    palette: MediaColors.md3
                    iconName: "media/previous"
                    iconSize: 16
                    padding: 5
                    onClicked: Equalizer.stepPreset(-1)
                }
                PanelIconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 3
                    anchors.verticalCenter: parent.verticalCenter
                    palette: MediaColors.md3
                    iconName: "media/next"
                    iconSize: 16
                    padding: 5
                    onClicked: Equalizer.stepPreset(1)
                }
            }
        }

        // Always takes its line, so the sliders don't jump while dragging.
        Text {
            readonly property real safe: Equalizer.preamp - Equalizer.overshoot

            width: content.innerWidth
            text: Equalizer.failed ? Strings.tr("eq.failed") : Equalizer.enabled && Equalizer.overshoot > 0.05 ? Strings.tr("eq.clips") + " " + root._db(safe) + " dB" : " "
            color: Equalizer.failed ? MediaColors.md3.error : MediaColors.md3.on_surface_variant
            font.pixelSize: 11
            font.underline: clipArea.containsMouse && clipArea.enabled

            MouseArea {
                id: clipArea
                anchors.fill: parent
                enabled: !Equalizer.failed && Equalizer.enabled && Equalizer.overshoot > 0.05
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: Equalizer.setPreamp(parent.safe)
            }
        }
    }
}
