import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.modules.infoPanel
import "skin"
import "skin/nfs.js" as Nfs
import "skin/nfspaint.js" as Paint

// NfsSkin
// -------
// Need for Speed Underground for Windows Media Player, by The Skins Factory
// (2003): a rev counter whose top needle is the volume and whose bottom one
// is the song. It came in seven paints; here it picks the one that goes with
// the cover unless told otherwise. Coordinates are the .wms's.
Item {
    id: root

    readonly property string art: Quickshell.shellDir + "/assets/icons/nfs/"

    signal visualiserRequested
    signal artworkRequested

    readonly property int paint: Settings.media.nfsColor || Paint.forColor(MediaColors.cover?.source_color)
    // Its own colours for the text and the playing row, per paint.
    readonly property color ink: ["#00AEEF", "#00AEEF", "#C4DF9B", "#D9A0D9", "#FFA6B0", "#F6B59F", "#FFF568"][root.paint - 1]
    readonly property color rowColor: ["#00539C", "#00539C", "#1c8a0d", "#784378", "#b8408f", "#BF350D", "#F2E000"][root.paint - 1]

    readonly property bool equalizerOpen: Settings.media.skinEqualizer
    readonly property bool playlistOpen: Settings.media.skinPlaylist
    readonly property bool onScreen: InfoPanel.panelOpen && InfoPanel.currentTab.id === "media"

    // Counts down instead of up, on a click.
    property bool remaining: false

    // The shutter: 0 shut, 1 open.
    property bool shutterOpen: true
    property real shutter: 0
    Behavior on shutter {
        NumberAnimation {
            duration: 900
        }
    }
    function moveShutter() {
        shutter = shutterOpen ? 1 : 0;
    }
    onShutterOpenChanged: moveShutter()
    onOnScreenChanged: if (onScreen)
        moveShutter()
    Component.onCompleted: if (onScreen)
        moveShutter()

    component Piece: Image {
        property string piece: ""
        source: root.art + piece + ".png"
        smooth: true
    }

    component Digit: SkinFrames {
        art: root.art + "digits"
        count: 10
    }

    Item {
        anchors.centerIn: parent
        width: 300 + (root.equalizerOpen || root.playlistOpen ? 361 : 0)
        height: InfoPanel.skinArt?.height ?? 298
        scale: InfoPanel.skinArt?.scale ?? 1

        Behavior on width {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Item {
            width: 300
            height: 298
            anchors.verticalCenter: parent.verticalCenter

            Piece {
                piece: "body-" + root.paint
            }

            // --- the dial ---------------------------------------------------
            SkinTitle {
                x: 62
                y: 118
                width: 177
                centred: true
                color: root.ink
                font.family: "Arial"
                font.bold: true
                font.pixelSize: 11
            }

            SkinDial {
                x: 81
                y: 65
                art: root.art + "volume"
                map: Nfs.dials["volume"]
                count: Nfs.strips["volume"]
                value: Audio.volume / 100
                onMoved: value => Audio.setVolume(value * 100)
            }

            SkinDial {
                id: seek

                property real dragged: 0

                x: 71
                y: 164
                art: root.art + "seek"
                map: Nfs.dials["seek"]
                count: Nfs.strips["seek"]
                interactive: Media.length > 0 && Media.canSeek
                value: Media.length > 0 ? (dragging ? dragged : Math.max(0, Math.min(1, Media.position / Media.length))) : 0
                onMoved: value => dragged = value
                onReleased: value => Media.seek(value * Media.length)
            }

            Piece {
                x: 108
                y: 102
                piece: "mat"
            }

            Item {
                id: clock

                readonly property int shown: Math.floor(Media.length * (root.remaining ? 1 - seek.value : seek.value))
                readonly property int minutes: Math.min(99, Math.floor(shown / 60))

                x: 120
                y: 168
                width: 59
                height: 14

                Piece {
                    visible: root.remaining
                    piece: "dash"
                }
                Digit {
                    x: 19
                    frame: Math.floor(clock.minutes / 10)
                }
                Digit {
                    x: 28
                    frame: clock.minutes % 10
                }
                Piece {
                    x: 33
                    piece: "colon"
                }
                Digit {
                    x: 41
                    frame: Math.floor(clock.shown % 60 / 10)
                }
                Digit {
                    x: 50
                    frame: clock.shown % 10
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.remaining = !root.remaining
                }
            }

            SkinButton {
                x: 58
                y: 134
                art: root.art + "logo"
                tip: Strings.tr("skin.player")
                onClicked: Media.raise()
            }

            // --- the left side ------------------------------------------------
            SkinButton {
                x: 44
                y: 37
                art: root.art + "minimize"
                onClicked: InfoPanel.close()
            }
            SkinButton {
                x: 55
                y: 11
                art: root.art + "full"
                tip: Strings.tr("skin.full")
                onClicked: root.visualiserRequested()
            }
            SkinButton {
                x: 87
                y: 10
                art: root.art + "close"
                onClicked: InfoPanel.close()
            }
            SkinButton {
                x: 64
                y: 52
                art: root.art + "open"
                tip: Strings.tr("skin.player")
                onClicked: Media.raise()
            }
            SkinButton {
                x: 37
                y: 86
                art: root.art + "screen"
                tip: Strings.tr("viz.title")
                onClicked: root.visualiserRequested()
            }
            SkinButton {
                x: 27
                y: 126
                held: root.playlistOpen
                art: root.art + "playlist"
                tip: Strings.tr("skin.playlist")
                onClicked: Settings.media.skinPlaylist = !root.playlistOpen
            }
            SkinButton {
                x: 32
                y: 168
                held: root.equalizerOpen
                art: root.art + "eq"
                tip: Strings.tr("eq.title")
                onClicked: Settings.media.skinEqualizer = !root.equalizerOpen
            }

            // --- the right side -------------------------------------------------
            SkinButton {
                x: 240
                y: 100
                art: root.art + "next"
                onClicked: Media.next()
            }
            SkinButton {
                x: 244
                y: 142
                art: root.art + "stop"
                onClicked: Media.stop()
            }
            SkinButton {
                x: 234
                y: 182
                art: root.art + (Media.isPlaying ? "pause" : "play")
                onClicked: Media.playPause()
            }
            SkinButton {
                x: 208
                y: 217
                art: root.art + "previous"
                onClicked: Media.previous()
            }
            SkinButton {
                x: 194
                y: 269
                art: root.art + "color"
                tip: Strings.tr("skin.paint") + ": " + (Settings.media.nfsColor || Strings.tr("skin.paint.auto"))
                onClicked: Settings.media.nfsColor = (Settings.media.nfsColor + 1) % 8
            }
            SkinButton {
                x: 215
                y: 257
                art: root.art + "info"
                tip: Strings.tr("skin.artwork")
                onClicked: root.artworkRequested()
            }
            SkinButton {
                x: 237
                y: 242
                held: !root.shutterOpen
                art: root.art + "shutter"
                tip: Strings.tr("skin.shutter")
                onClicked: root.shutterOpen = !root.shutterOpen
            }

            SkinFrames {
                x: 54
                y: 52
                visible: root.shutter < 1
                art: root.art + "shutter-plates"
                count: Nfs.strips["shutter-plates"]
                frame: Math.round(root.shutter * (count - 1))

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shutterOpen = true
                }
            }
        }

        // --- the windows ------------------------------------------------------
        Column {
            x: 308
            anchors.verticalCenter: parent.verticalCenter

            NfsWindow {
                visible: root.equalizerOpen
                art: root.art
                paint: root.paint

                NfsEqualizer {
                    x: 33
                    y: 35
                    art: root.art
                    onVisualiserRequested: root.visualiserRequested()
                }
                SkinButton {
                    x: 264
                    y: 6
                    art: root.art + "reset"
                    tip: Strings.tr("eq.reset")
                    onClicked: {
                        Equalizer.reset();
                        Audio.setBalance(0);
                    }
                }
                SkinButton {
                    x: 285
                    y: 6
                    art: root.art + "close"
                    onClicked: Settings.media.skinEqualizer = false
                }
            }

            NfsWindow {
                visible: root.playlistOpen
                art: root.art
                paint: root.paint
                recesses: 3

                SkinPlaylist {
                    x: 34
                    y: 37
                    width: 285
                    height: 132
                    visible: root.playlistOpen && root.onScreen
                    ink: "#c4c7d4"
                    currentInk: root.paint === 7 ? "#333333" : "white"
                    faintInk: "#9fa2b0"
                    headingColor: root.ink
                    currentColor: root.rowColor
                    hoverColor: "#2a2c34"
                    fontFamily: "Arial"
                    fontSize: 11
                }
                SkinButton {
                    x: 243
                    y: 6
                    held: Media.shuffle
                    art: root.art + "shuffle"
                    tip: Strings.tr("skin.shuffle")
                    onClicked: Media.toggleShuffle()
                }
                SkinButton {
                    x: 264
                    y: 6
                    held: Media.looping
                    art: root.art + "repeat"
                    tip: Strings.tr("skin.repeat")
                    onClicked: Media.cycleLoop()
                }
                SkinButton {
                    x: 285
                    y: 6
                    art: root.art + "close"
                    onClicked: Settings.media.skinPlaylist = false
                }
            }
        }
    }
}
