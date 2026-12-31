import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.widgets
import qs.modules.infoPanel
import "skin"

// HeadspaceSkin
// -------------
// The Windows Media Player 7 skin, rebuilt: a green head whose forehead is
// a screen, with the transport buttons and the seek bar on the face.
//
// Everything below is written in the skin's own pixel coordinates and
// scaled as one piece, the same way the Win7 gadgets in widgets/ are. Two
// coordinate spaces matter and they are not the same one:
//
//   * the .wms lays the whole thing out in a 760-wide view, with the head
//     subview at x=261 — that's where the ear offsets (207 and 462) come
//     from, and why they're negative once you measure from the head;
//   * everything inside the head (the screen, the buttons, the slider) is
//     relative to the head bitmap itself.
//
// So the canvas here is the head plus however far each ear sticks out, and
// `artX` shifts head-relative numbers into it.
//
// The ears are the ends of two drawers that live behind the head: the left
// one is the equaliser and the right one the playlist. They slide out from
// their handle or from the buttons at the temples.
Item {
    id: root

    readonly property string art: Quickshell.shellDir + "/assets/icons/headspace/"

    // Native sizes, measured off the bitmaps and the .wms.
    readonly property int headWidth: 234
    readonly property int headHeight: 394

    // How far each drawer reaches past the head, shut and open. The .wms has
    // them at 207 -> 0 and 277 -> 488, with the head at 261.
    readonly property bool equalizerOpen: Settings.media.skinEqualizer
    readonly property bool playlistOpen: Settings.media.skinPlaylist
    property real leftReach: root.equalizerOpen ? 261 : 54
    property real rightReach: root.playlistOpen ? 265 : 54

    // The panel grows over the same time and curve — see InfoPanel.
    Behavior on leftReach {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }
    Behavior on rightReach {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    readonly property real artWidth: root.headWidth + root.leftReach + root.rightReach
    readonly property int artHeight: root.headHeight

    function artX(headRelative) {
        return root.leftReach + headRelative;
    }

    // "info" or "spectrum" — what the forehead shows.
    readonly property string screen: Settings.media.headspaceScreen ?? "info"

    signal visualiserRequested

    function toggleEqualizer() {
        Settings.media.skinEqualizer = !root.equalizerOpen;
    }

    function togglePlaylist() {
        Settings.media.skinPlaylist = !root.playlistOpen;
    }

    // The little panel that drops from under the brow to change preset.
    property bool chooserOpen: false

    Item {
        id: canvas

        anchors.centerIn: parent
        width: root.artWidth
        height: root.artHeight
        // By height alone: the panel is always made wide enough, and following
        // the width as well made the head breathe while a drawer opened.
        scale: parent.height / root.artHeight

        // --- the drawers --------------------------------------------------
        //
        // Behind everything: in the .wms they're zIndex -1. Pieces and
        // positions are its own; only the ear shows while one is shut.
        component Piece: Image {
            property string piece: ""
            source: root.art + piece + ".png"
            smooth: true
        }

        // The recess the controls sit in: a flat green with a bevel of four
        // strips.
        component Recess: Rectangle {
            id: recess
            y: 10
            height: 140
            color: "#285F03"

            // Clicks between the controls stay in the drawer instead of
            // reaching the visualisation behind the tab.
            MouseArea {
                anchors.fill: parent
            }

            Piece {
                x: 10
                width: recess.width - 15
                piece: "drawer-inner-top"
            }
            Piece {
                x: 10
                y: 137
                width: recess.width - 15
                piece: "drawer-inner-bottom"
            }
            Piece {
                piece: "drawer-inner-left"
            }
            Piece {
                x: recess.width - 5
                piece: "drawer-inner-right"
            }
        }

        Item {
            id: leftDrawer

            readonly property bool out: root.leftReach > 54

            z: -1
            y: 86
            width: 267
            height: 170

            Item {
                visible: leftDrawer.out

                Piece {
                    x: 84
                    width: 168
                    piece: "left-drawer-top"
                }
                Piece {
                    x: 84
                    y: 150
                    piece: "left-drawer-bottom"
                }
                Piece {
                    x: 251
                    piece: "left-drawer-edge"
                }
                Recess {
                    x: 84
                    width: 171

                    SkinEqualizer {
                        anchors.fill: parent
                        art: root.art
                    }
                }
            }

            Piece {
                piece: "left-ear"
            }

            SkinButton {
                x: 8
                y: 66
                art: root.art + (root.equalizerOpen ? "left-handle-close" : "left-handle-open")
                tip: Strings.tr("eq.title")
                onClicked: root.toggleEqualizer()
            }

            SkinButton {
                x: 72
                y: 7
                visible: leftDrawer.out
                art: root.art + "left-close"
                onClicked: root.toggleEqualizer()
            }
        }

        Item {
            id: rightDrawer

            readonly property bool out: root.rightReach > 54

            z: -1
            x: canvas.width - width
            y: 86
            width: 272
            height: 170

            Item {
                visible: rightDrawer.out

                Piece {
                    piece: "right-drawer-edge"
                }
                Piece {
                    x: 13
                    piece: "right-drawer-top"
                }
                Piece {
                    x: 13
                    y: 150
                    piece: "right-drawer-bottom"
                }
                Recess {
                    x: 13
                    width: 172

                    SkinPlaylist {
                        anchors.fill: parent
                        visible: rightDrawer.out && root.visible && InfoPanel.panelOpen
                    }
                }
            }

            Piece {
                x: 185
                piece: "right-ear"
            }

            SkinButton {
                x: 246
                y: 65
                art: root.art + (root.playlistOpen ? "right-handle-close" : "right-handle-open")
                tip: Strings.tr("skin.playlist")
                onClicked: root.togglePlaylist()
            }

            SkinButton {
                x: 189
                y: 7
                visible: rightDrawer.out
                art: root.art + "right-close"
                onClicked: root.togglePlaylist()
            }
        }

        // --- the screen in the forehead --------------------------------
        //
        // The head bitmap's whole interior is transparent — the helmet is
        // only a thin frame — so this panel is what hides the speakers
        // behind the forehead, exactly as the skin's own vid_bkgd.bmp
        // does. Its rect is the .wms's screen subview.
        //
        // WMP put the visualisation in here. Ours is behind the whole tab
        // instead, so this screen carries what the head otherwise never
        // says — the cover and the track — and flips to its own green
        // spectrum when you press the nose.
        Item {
            x: root.artX(9)
            y: 59
            width: 216
            height: 159
            clip: true

            Image {
                source: root.art + "screen.png"
                smooth: true
            }

            // --- cover and track ---------------------------------------
            Item {
                anchors.fill: parent
                visible: root.screen === "info"

                Image {
                    id: cover

                    x: 10
                    width: 92
                    height: 92
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Media.artUrl.length > 0
                    source: Media.artUrlLarge
                    sourceSize.width: 276
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                }

                // Beside the cover, not under it: the screen is wider than
                // it is tall, and a column under a 92px cover had nowhere
                // to go. Marquees because a title routinely outruns the
                // 100px that leaves.
                Column {
                    anchors {
                        left: cover.right
                        leftMargin: 10
                        right: parent.right
                        rightMargin: 10
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: 3

                    MarqueeText {
                        width: parent.width
                        text: Media.available ? (Media.title || Strings.tr("media.unknownTitle")) : Strings.tr("media.nothing")
                        color: "white"
                        font.pixelSize: 12
                        font.bold: true
                    }

                    MarqueeText {
                        width: parent.width
                        visible: Media.available
                        text: Media.artist || Strings.tr("media.unknownArtist")
                        color: "#b5e08a"
                        font.pixelSize: 10
                    }

                    MarqueeText {
                        width: parent.width
                        visible: Media.available && text.length > 0
                        text: Media.album || ""
                        color: "#8fb86a"
                        font.pixelSize: 9
                    }
                }
            }

            // --- the other screen: cava, in the skin's greens ----------
            Row {
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    margins: 10
                }
                visible: root.screen === "spectrum"
                spacing: 2

                Repeater {
                    model: Cava.barCount

                    delegate: Rectangle {
                        required property int index

                        readonly property real level: Cava.bars[index] ?? 0

                        width: (216 - 20 - 2 * (Cava.barCount - 1)) / Cava.barCount
                        height: Math.max(2, level * 128)
                        anchors.bottom: parent.bottom
                        color: "#7ce000"

                        Behavior on height {
                            NumberAnimation {
                                duration: 90
                                easing.type: Easing.OutQuad
                            }
                        }
                    }
                }
            }
        }

        // --- the visualisation chooser -------------------------------------
        //
        // Between the screen and the head, so it comes out from under the
        // brow.
        Item {
            id: chooser

            x: root.artX(30)
            y: root.chooserOpen ? 59 : 33
            width: 174
            height: 26
            visible: y > 33

            Behavior on y {
                NumberAnimation {
                    duration: 120
                }
            }

            Piece {
                piece: "viz-drop"
            }

            SkinButton {
                x: 9
                y: 3
                art: root.art + "viz-previous"
                onClicked: Visualizer.previous()
            }

            MarqueeText {
                x: 33
                width: 100
                anchors.verticalCenter: parent.verticalCenter
                text: Visualizer.available ? (Visualizer.presetName || Strings.tr("viz.unknown")) : Strings.tr("viz.off")
                color: "black"
                font.pixelSize: 9
            }

            SkinButton {
                x: 135
                y: 3
                art: root.art + "viz-next"
                onClicked: Visualizer.next()
            }

            SkinButton {
                x: 157
                y: 8
                art: root.art + "viz-close"
                onClicked: root.chooserOpen = false
            }
        }

        // Its own rect, not the canvas's: the canvas is wider by the ears'
        // overhang, and filling it stretched the head half as wide again —
        // which is what was swallowing the speakers.
        Image {
            x: root.artX(0)
            y: 0
            width: root.headWidth
            height: root.headHeight
            source: root.art + "head.png"
            smooth: true
            // Native art is 234 wide; ask for more so the scale-up stays
            // sharp on a panel that gives it ~300.
            sourceSize.width: 702
            asynchronous: true
        }

        // --- transport --------------------------------------------------
        //
        // One 144x25 strip holds all five buttons, with a mapping bitmap
        // beside it whose flat colours are the hit regions. Rather than
        // hit-test a colour at runtime, the regions were measured off that
        // bitmap once: five 23x23 cells at these offsets.
        //
        // Each button shows the hover/down strip clipped to its own cell,
        // which is how the original gets per-button states out of
        // whole-strip art.
        Item {
            id: controls

            x: root.artX(48)
            y: 31
            width: 144
            height: 25

            Image {
                anchors.fill: parent
                source: root.art + "controls-default.png"
                sourceSize.width: 432
                smooth: true
            }

            component Key: Item {
                id: key

                property int cell: 0
                property bool live: true

                signal activated

                x: key.cell
                y: 1
                width: 23
                height: 23
                opacity: key.live ? 1 : 0.5

                Item {
                    anchors.fill: parent
                    clip: true
                    visible: keyArea.containsMouse && key.live

                    Image {
                        x: -key.cell
                        y: -1
                        width: controls.width
                        height: controls.height
                        source: root.art + (keyArea.pressed ? "controls-down.png" : "controls-hover.png")
                        sourceSize.width: 432
                        smooth: true
                    }
                }

                MouseArea {
                    id: keyArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: key.live
                    cursorShape: Qt.PointingHandCursor
                    onClicked: key.activated()
                }
            }

            Key {
                cell: 1
                live: Media.canGoPrevious
                onActivated: Media.previous()
            }

            Key {
                cell: 26
                onActivated: Media.playPause()
            }

            Key {
                cell: 52
                onActivated: Media.stop()
            }

            Key {
                cell: 77
                live: Media.canGoNext
                onActivated: Media.next()
            }

            Key {
                cell: 119
                onActivated: root.chooserOpen = !root.chooserOpen
            }
        }

        // The pause face is its own bitmap laid over the play cell, exactly
        // as the skin does it — the strip only has a play button.
        Image {
            x: root.artX(74)
            y: 32
            width: 23
            height: 23
            visible: Media.isPlaying
            source: root.art + "pause-default.png"
            sourceSize.width: 69
            smooth: true

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Media.playPause()
            }
        }

        // --- the rest of the face -------------------------------------------

        // Minimise and close. There's one thing to put away here, the panel,
        // so both do that.
        SkinButton {
            x: root.artX(101)
            y: 4
            art: root.art + "minimize"
            onClicked: InfoPanel.close()
        }

        SkinButton {
            x: root.artX(116)
            y: 4
            art: root.art + "close"
            onClicked: InfoPanel.close()
        }

        SkinButton {
            x: root.artX(15)
            y: 214
            art: root.art + "eq"
            tip: Strings.tr("eq.title")
            onClicked: root.toggleEqualizer()
        }

        SkinButton {
            x: root.artX(204)
            y: 214
            art: root.art + "playlist"
            tip: Strings.tr("skin.playlist")
            onClicked: root.togglePlaylist()
        }

        // "Return to Full Mode": the visualisation, full screen.
        SkinButton {
            x: root.artX(101)
            y: 232
            art: root.art + "full"
            tip: Strings.tr("skin.full")
            onClicked: root.visualiserRequested()
        }

        // The nose: no art of its own, just a region of the face that
        // does something. Flips the screen between the track and the
        // spectrum.
        MouseArea {
            // Measured off the face in head.png: the bridge down to the
            // tip, generously, since there's nothing around it to hit by
            // mistake.
            x: root.artX(92)
            y: 266
            width: 52
            height: 84
            cursorShape: Qt.PointingHandCursor
            onClicked: Settings.media.headspaceScreen = root.screen === "info" ? "spectrum" : "info"
        }

        // --- seek --------------------------------------------------------
        Item {
            id: seek

            x: root.artX(39)
            y: 223
            width: 163
            height: 9

            readonly property real progress: Media.length > 0 ? Math.max(0, Math.min(1, (dragging ? dragPosition : Media.position) / Media.length)) : 0
            property bool dragging: false
            property real dragPosition: 0

            Image {
                anchors.fill: parent
                source: root.art + "seek-back.png"
                sourceSize.width: 489
                smooth: true
            }

            Item {
                width: parent.width * seek.progress
                height: parent.height
                clip: true

                Image {
                    width: seek.width
                    height: seek.height
                    source: root.art + "seek-fore.png"
                    sourceSize.width: 489
                    smooth: true
                }
            }

            Image {
                x: seek.progress * (seek.width - width)
                width: 18
                height: 9
                source: root.art + "thumb.png"
                sourceSize.width: 54
                smooth: true
            }

            MouseArea {
                anchors.fill: parent
                enabled: Media.length > 0
                cursorShape: Qt.PointingHandCursor

                function positionFromX(x) {
                    return Math.max(0, Math.min(1, x / seek.width)) * Media.length;
                }

                onPressed: mouse => {
                    seek.dragging = true;
                    seek.dragPosition = positionFromX(mouse.x);
                }
                onPositionChanged: mouse => {
                    if (seek.dragging)
                        seek.dragPosition = positionFromX(mouse.x);
                }
                onReleased: {
                    Media.seek(seek.dragPosition);
                    seek.dragging = false;
                }
            }
        }
    }
}
