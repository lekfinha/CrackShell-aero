import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.widgets
import qs.modules.infoPanel
import "skin"
import "skin/half-life-2.js" as HalfLife

// HalfLifeSkin
// ------------
// Half-Life 2 for Windows Media Player, by The Skins Factory (2003). The
// body is one bitmap with everything else laid on it at the .wms's own
// coordinates; the seek bar and the volume are the two halves of the ring
// around the logo, and a shutter closes over the lot.
//
// Its equaliser and playlist were windows of their own. Here they stack
// beside the body, and the panel makes room — see InfoPanel.skinArt.
Item {
    id: root

    readonly property string art: Quickshell.shellDir + "/assets/icons/half-life-2/"
    readonly property color orange: "#FF7A22"

    signal visualiserRequested

    readonly property bool equalizerOpen: Settings.media.skinEqualizer
    readonly property bool playlistOpen: Settings.media.skinPlaylist
    readonly property bool windowsOpen: root.equalizerOpen || root.playlistOpen

    // 0 shut, 1 open. Every frame of the three animations hangs off this
    // one number, so closing is opening backwards.
    property real shutter: 0
    property bool shutterOpen: true
    readonly property bool uncovered: root.shutter === 1

    function part(from, to) {
        return Math.max(0, Math.min(1, (root.shutter - from) / (to - from)));
    }

    NumberAnimation {
        id: shutterMove
        target: root
        property: "shutter"
        duration: 2200
    }
    function moveShutter() {
        shutterMove.to = root.shutterOpen ? 1 : 0;
        shutterMove.restart();
    }
    onShutterOpenChanged: moveShutter()

    // It opens in front of whoever put the skin on, not behind a shut panel.
    readonly property bool onScreen: InfoPanel.panelOpen && InfoPanel.currentTab.id === "media"
    onOnScreenChanged: if (onScreen && shutter === 0 && shutterOpen)
        moveShutter()
    Component.onCompleted: if (onScreen)
        moveShutter()

    function clock(seconds) {
        return String(Math.floor(seconds / 60)).padStart(2, "0") + ":" + String(Math.floor(seconds % 60)).padStart(2, "0");
    }

    component Piece: Image {
        property string piece: ""
        source: root.art + piece + ".png"
        smooth: true
    }

    component Label: Text {
        color: root.orange
        font.family: "Arial"
        font.bold: true
        font.pixelSize: 11
    }

    Item {
        id: canvas

        anchors.centerIn: parent
        width: 326 + (root.windowsOpen ? 438 : 0)
        height: InfoPanel.skinArt?.height ?? 300

        Behavior on width {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        // --- the body -----------------------------------------------------
        Item {
            id: body

            width: 326
            height: 300
            anchors.verticalCenter: parent.verticalCenter

            Piece {
                piece: "body"
            }

            Item {
                anchors.fill: parent
                visible: root.shutter > 0.4

                SkinDial {
                    id: seek

                    property real dragged: 0

                    x: 67
                    y: 127
                    art: root.art + "seek"
                    map: HalfLife.dials["seek"]
                    count: HalfLife.strips["seek"]
                    interactive: Media.length > 0 && Media.canSeek
                    value: Media.length > 0 ? (dragging ? dragged : Math.max(0, Math.min(1, Media.position / Media.length))) : 0
                    onMoved: value => dragged = value
                    onReleased: value => Media.seek(value * Media.length)
                }

                SkinDial {
                    x: 175
                    y: 96
                    art: root.art + "volume"
                    map: HalfLife.dials["volume"]
                    count: HalfLife.strips["volume"]
                    value: Audio.volume / 100
                    onMoved: value => Audio.setVolume(value * 100)
                }

                // The logo, or the cover where it was; either one swaps.
                SkinButtonGroup {
                    x: 103
                    y: 101
                    visible: !cover.visible
                    art: root.art + "logo"
                    map: HalfLife.groups["logo"]
                    tips: [Strings.tr("skin.cover")]
                    onActivated: Settings.media.halfLifeCover = true
                }

                Image {
                    id: cover
                    x: 109
                    y: 107
                    width: 82
                    height: 82
                    visible: Settings.media.halfLifeCover && Media.artUrl.length > 0
                    source: visible ? Media.artUrlLarge : ""
                    sourceSize.width: 246
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -2
                        color: "transparent"
                        border.width: 2
                        border.color: root.orange
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Settings.media.halfLifeCover = false
                    }
                }

                SkinButtonGroup {
                    x: 133
                    y: 195
                    art: root.art + "open"
                    map: HalfLife.groups["open"]
                    tips: [Strings.tr("skin.player")]
                    dead: Media.canRaise ? [] : [0]
                    onActivated: Media.raise()
                }

                MarqueeText {
                    // Centred while it fits, scrolling when it doesn't.
                    x: 87 + Math.max(0, (129 - implicitWidth) / 2)
                    y: 78
                    width: Math.min(129, implicitWidth)
                    text: Media.available ? [Media.artist, Media.title].filter(t => t).join(" - ") : Strings.tr("media.nothing")
                    color: root.orange
                    font.family: "Arial"
                    font.bold: true
                    font.pixelSize: 13
                }

                Piece {
                    x: 71
                    y: 79
                    piece: "meta"
                }

                Label {
                    x: 76
                    y: 97
                    width: 47
                    horizontalAlignment: Text.AlignHCenter
                    text: root.clock(seek.value * Media.length)
                }

                Label {
                    x: 69
                    y: 113
                    width: 45
                    horizontalAlignment: Text.AlignHCenter
                    visible: Media.length > 0
                    text: root.clock(Media.length)
                }
            }

            // The plate that rolls up over the logo, inside the glass.
            SkinFrames {
                x: 59
                y: 56
                visible: !root.uncovered
                art: root.art + "shutter-inner"
                count: HalfLife.strips["shutter-inner"]
                frame: Math.round(root.part(0.45, 1) * (count - 1))
            }

            Piece {
                x: 57
                y: 54
                piece: "glass"
            }

            SkinButtonGroup {
                x: 229
                y: 23
                art: root.art + "transport"
                map: HalfLife.groups["transport"]
                dead: [Media.canGoPrevious ? -1 : 0, Media.canGoNext ? -1 : 3]
                onActivated: index => [Media.previous, Media.playPause, Media.stop, Media.next][index]()
            }

            SkinButtonGroup {
                x: 258
                y: 27
                visible: Media.isPlaying
                art: root.art + "pause"
                map: HalfLife.groups["pause"]
                onActivated: Media.playPause()
            }

            SkinButton {
                x: 193
                y: 46
                art: root.art + "shutter"
                tip: Strings.tr("skin.shutter")
                onClicked: root.shutterOpen = !root.shutterOpen
            }

            SkinButton {
                x: 40
                y: 189
                art: root.art + "mute"
                opacity: Audio.muted ? 0.45 : 1
                tip: Strings.tr(Audio.muted ? "audio.unmute" : "audio.mute")
                onClicked: Audio.toggleMuted()
            }

            SkinButtonGroup {
                x: 120
                y: 239
                art: root.art + "views"
                map: HalfLife.groups["views"]
                tips: [Strings.tr("skin.full"), Strings.tr("eq.title"), Strings.tr("skin.playlist")]
                onActivated: index => {
                    if (index === 0)
                        root.visualiserRequested();
                    else if (index === 1)
                        Settings.media.skinEqualizer = !root.equalizerOpen;
                    else
                        Settings.media.skinPlaylist = !root.playlistOpen;
                }
            }

            SkinButtonGroup {
                x: 247
                y: 120
                art: root.art + "window"
                map: HalfLife.groups["window"]
                tips: ["", Strings.tr("skin.full"), ""]
                onActivated: index => index === 1 ? root.visualiserRequested() : InfoPanel.close()
            }

            // The covers: orange plates over the transport, blades over the
            // glass. They take the clicks while they're there.
            SkinFrames {
                x: 206
                visible: root.shutter < 0.6
                art: root.art + "shutter-top"
                count: HalfLife.strips["shutter-top"]
                frame: Math.round(root.part(0.2, 0.55) * (count - 1))

                MouseArea {
                    x: 20
                    width: parent.width - 20
                    height: parent.height
                }
            }

            SkinFrames {
                x: 52
                y: 50
                visible: root.shutter < 0.4
                art: root.art + "shutter-outer"
                count: HalfLife.strips["shutter-outer"]
                frame: Math.round(root.part(0, 0.35) * (count - 1))

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shutterOpen = true
                }
            }
        }

        // --- the windows --------------------------------------------------
        Column {
            x: 334
            anchors.verticalCenter: parent.verticalCenter

            HalfLifeWindow {
                width: 430
                height: 239
                visible: root.equalizerOpen
                art: root.art
                tools.art: root.art + "step-tools"
                tools.map: HalfLife.groups["step-tools"]
                tools.tips: [Strings.tr("eq.previous"), Strings.tr("eq.next"), ""]
                tools.onActivated: index => index === 2 ? Settings.media.skinEqualizer = false : Equalizer.stepPreset(index === 0 ? -1 : 1)

                HalfLifeEqualizer {
                    x: -1
                    y: -1
                    art: root.art
                    onVisualiserRequested: root.visualiserRequested()
                }
            }

            HalfLifeWindow {
                width: 430
                height: 226
                visible: root.playlistOpen
                art: root.art
                tools.art: root.art + "list-tools"
                tools.map: HalfLife.groups["list-tools"]
                tools.tips: [Strings.tr("skin.shuffle"), Strings.tr("skin.repeat"), ""]
                tools.held: [Media.shuffle ? 0 : -1, Media.looping ? 1 : -1]
                tools.onActivated: index => {
                    if (index === 0)
                        Media.toggleShuffle();
                    else if (index === 1)
                        Media.cycleLoop();
                    else
                        Settings.media.skinPlaylist = false;
                }

                SkinPlaylist {
                    anchors.fill: parent
                    visible: root.playlistOpen && root.onScreen
                    ink: "#FF7A22"
                    currentInk: "white"
                    faintInk: "#c0602a"
                    headingColor: "#8a8a8a"
                    currentColor: "#FF7A22"
                    hoverColor: "#40200a"
                    fontFamily: "Arial"
                    fontSize: 12
                }
            }
        }
    }
}
