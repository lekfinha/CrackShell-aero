import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.modules.infoPanel
import "skin"
import "skin/nature.js" as Nature

// NatureSkin
// ----------
// The leaf out of Plus! for Windows XP, 2001: a ladybird for the volume, and
// a second leaf that slides out from under the first with the equaliser or
// the playlist on it. Coordinates are the .wms's, less the 111 its view kept
// free above for the 320x240 screen.
Item {
    id: root

    readonly property string art: Quickshell.shellDir + "/assets/icons/nature/"
    readonly property color ink: "#CCFF00"

    signal visualiserRequested

    readonly property string pane: Settings.media.skinPane
    readonly property string screen: Settings.media.skinScreen === "cover" ? "cover" : "spectrum"

    property real opened: root.pane ? 1 : 0
    Behavior on opened {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    // What the drawer button brings back.
    property string lastPane: "playlist"
    onPaneChanged: if (pane)
        lastPane = pane
    Component.onCompleted: if (pane)
        lastPane = pane

    function show(pane) {
        Settings.media.skinPane = root.pane === pane ? "" : pane;
    }

    component Label: Text {
        color: root.ink
        font.family: "Verdana"
        font.pixelSize: 12
    }

    Item {
        anchors.centerIn: parent
        width: 419
        height: 375 + 98 * root.opened
        scale: InfoPanel.skinArt?.scale ?? 1

        Image {
            x: 26
            source: root.art + "base.png"
            smooth: true
        }

        // --- the drawer ---------------------------------------------------
        Image {
            x: 82
            y: 46 + 160 * root.opened
            source: root.art + "drawer.png"
            smooth: true

            MouseArea {
                x: 12
                y: 60
                width: 200
                height: 150
                enabled: root.opened === 1
            }

            SkinButton {
                x: 188
                y: 40
                visible: root.opened === 1
                art: root.art + "close"
                onClicked: Settings.media.skinPane = ""
            }

            SkinEqualizer {
                x: 26
                y: 64
                width: 171
                height: 130
                visible: root.opened > 0 && root.lastPane === "equalizer"
                art: root.art
                ink: root.ink
                linkColor: root.ink
            }

            SkinPlaylist {
                x: 20
                y: 62
                width: 184
                height: 132
                visible: root.opened > 0 && root.lastPane === "playlist" && InfoPanel.panelOpen
                faintInk: root.ink
                headingColor: root.ink
                currentColor: "#4c7a0c"
                hoverColor: "#33520a"
            }

            SkinButtonGroup {
                x: 4
                y: 213
                art: root.art + "options"
                map: Nature.groups["options"]
                tips: [Strings.tr("skin.spectrum"), Strings.tr("skin.cover"), Strings.tr("eq.title"), Strings.tr("skin.playlist")]
                onActivated: index => {
                    if (index < 2)
                        Settings.media.skinScreen = index === 0 ? "spectrum" : "cover";
                    else
                        root.show(index === 2 ? "equalizer" : "playlist");
                }
            }

            SkinButton {
                x: 183
                y: 218
                art: root.art + "handle"
                tip: Strings.tr(root.lastPane === "equalizer" ? "eq.title" : "skin.playlist")
                onClicked: root.show(root.lastPane)
            }
        }

        // --- the leaf -------------------------------------------------------
        Image {
            source: root.art + "body.png"
            smooth: true

            SkinScreen {
                x: 91
                y: 58
                width: 201
                height: 127
                round: false
                pitch: 8
                mode: root.screen
                light: "#e6ff7a"
                dark: "#5c9a10"

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.visualiserRequested()
                }
            }

            SkinTitle {
                x: 122
                y: 43
                width: 125
                centred: true
                color: root.ink
                font.family: "Verdana"
                font.pixelSize: 12
            }

            Label {
                x: 254
                y: 43
                width: 40
                horizontalAlignment: Text.AlignHCenter
                visible: Media.available
                text: Media.clock(seek.value * Media.length)
            }

            SkinButtonGroup {
                x: 168
                y: 4
                art: root.art + "screen"
                map: Nature.groups["screen"]
                tips: [Strings.tr("skin.player"), Strings.tr("skin.spectrum"), Strings.tr("skin.cover"), Strings.tr("skin.full")]
                onActivated: index => {
                    if (index === 0)
                        Media.raise();
                    else if (index === 3)
                        root.visualiserRequested();
                    else
                        Settings.media.skinScreen = index === 1 ? "spectrum" : "cover";
                }
            }

            SkinSeek {
                id: seek
                x: 96
                y: 185
                width: 115
                height: 17
                art: root.art + "seek"
            }

            SkinButtonGroup {
                x: 102
                y: 190
                art: root.art + "transport"
                map: Nature.groups["transport"]
                disabledArt: true
                dead: [Media.canGoPrevious ? -1 : 0, Media.isPlaying ? 2 : 1, Media.available ? -1 : 3, Media.canGoNext ? -1 : 4]
                onActivated: index => [Media.previous, Media.playPause, Media.playPause, Media.stop, Media.next][index]()
            }

            SkinSlider {
                x: 291
                y: 78
                width: 25
                height: 82
                vertical: true
                art: root.art + "volume"
                value: Audio.volume
                onMoved: value => Audio.setVolume(value)
            }

            SkinButton {
                x: 326
                y: 75
                art: root.art + "quit"
                onClicked: InfoPanel.close()
            }
            SkinButton {
                x: 326
                y: 95
                art: root.art + "minimize"
                onClicked: InfoPanel.close()
            }
        }
    }
}
