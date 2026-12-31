import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.widgets
import qs.modules.infoPanel
import "skin"
import "skin/cerulean.js" as Cerulean

// CeruleanSkin
// ------------
// The blue woman out of Windows Media Player 7: one eye is hers and the other
// is a round screen with the spectrum in it, the seek bar crosses her
// forehead, and the equaliser and the playlist are on a screen that rises
// from behind it.
//
// Coordinates are the .wms's, whose view is 412 tall with the top 106 empty
// until that screen comes up. `at()` turns its y into ours.
Item {
    id: root

    readonly property string art: Quickshell.shellDir + "/assets/icons/cerulean/"

    signal visualiserRequested

    readonly property string pane: Settings.media.skinPane
    readonly property var eyes: ["spectrum", "cover", "iris"]
    readonly property string eye: root.eyes.indexOf(Settings.media.skinScreen) >= 0 ? Settings.media.skinScreen : "spectrum"

    // 0 shut, 1 up. The panel grows along with it, see InfoPanel.
    property real raised: root.pane ? 1 : 0
    Behavior on raised {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    function show(pane) {
        Settings.media.skinPane = root.pane === pane ? "" : pane;
    }

    // Which one to go on drawing while the screen goes back down.
    property string lastPane: "equalizer"
    onPaneChanged: if (pane)
        lastPane = pane
    Component.onCompleted: if (pane)
        lastPane = pane

    component Piece: Image {
        property string piece: ""
        source: root.art + piece + ".png"
        smooth: true
    }

    Item {
        id: canvas

        function at(y) {
            return y - 106 * (1 - root.raised);
        }

        anchors.centerIn: parent
        width: 237
        height: 306 + 106 * root.raised
        scale: InfoPanel.skinArt?.scale ?? 1

        // --- the screen behind the forehead ------------------------------
        Item {
            id: screen

            // Comes up narrow and opens sideways, as the original did one
            // after the other.
            readonly property real spread: Math.max(0, root.raised * 2 - 1)

            z: 2
            y: canvas.at(145 * (1 - root.raised))
            width: parent.width
            height: 164

            Piece {
                x: 89
                piece: "screen-middle"
            }
            Piece {
                x: 42 - 31 * screen.spread
                piece: "screen-left"
            }
            Piece {
                x: 119 + 31 * screen.spread
                piece: "screen-right"
            }

            SkinButton {
                x: 197
                y: 3
                visible: root.raised === 1
                art: root.art + "close"
                onClicked: Settings.media.skinPane = ""
            }

            // Keeps clicks between the controls from reaching the
            // visualisation behind the tab.
            MouseArea {
                anchors.fill: parent
                anchors.margins: 14
                enabled: root.raised === 1
            }

            Loader {
                x: 34
                y: 20
                width: 172
                height: 120
                active: root.raised > 0
                opacity: screen.spread
                sourceComponent: root.lastPane === "playlist" ? playlist : equalizer
            }
        }

        Component {
            id: equalizer
            SkinEqualizer {
                art: root.art
                ink: "#0b1a4a"
                linkColor: "#0b1a4a"
                linkHoverColor: "white"
            }
        }

        Component {
            id: playlist
            SkinPlaylist {
                visible: InfoPanel.panelOpen
                ink: "#050001"
                faintInk: "#26356b"
                headingColor: "#0b1a4a"
                currentColor: "#c3cff2"
                hoverColor: "#aebcea"
            }
        }

        // --- the head -----------------------------------------------------
        Piece {
            z: 1
            x: 24
            y: canvas.at(106)
            piece: "forehead"
        }

        // The round screen, under the face so its rim frames it.
        SkinScreen {
            id: eyeScreen

            z: 2
            x: 131
            y: canvas.at(170 + 33)
            width: 78
            height: 78
            mode: root.eye

            SkinFrames {
                id: iris
                x: -2
                y: -2
                visible: root.eye === "iris"
                art: root.art + "iris"
                count: Cerulean.strips["iris"]

                NumberAnimation on frame {
                    running: iris.visible && Media.isPlaying && InfoPanel.panelOpen
                    loops: Animation.Infinite
                    from: 0
                    to: iris.count
                    duration: 1100
                }
            }
        }

        Piece {
            id: face
            z: 3
            y: canvas.at(170)
            piece: "face"
        }

        MouseArea {
            z: 3
            anchors.fill: eyeScreen
            cursorShape: Qt.PointingHandCursor
            onClicked: root.visualiserRequested()
        }

        // --- the face's buttons, relative to it -----------------------------
        Item {
            z: 4
            y: face.y

            SkinButtonGroup {
                x: 45
                y: 6
                art: root.art + "panes"
                map: Cerulean.groups["panes"]
                tips: [Strings.tr("eq.title"), Strings.tr("skin.playlist")]
                held: root.pane === "equalizer" ? [0] : root.pane === "playlist" ? [1] : []
                onActivated: index => root.show(index === 0 ? "equalizer" : "playlist")
            }

            // Play goes blank while it plays and pause while it doesn't,
            // like the original's.
            SkinButtonGroup {
                x: 115
                y: 9
                art: root.art + "transport"
                map: Cerulean.groups["transport"]
                disabledArt: true
                dead: [Media.canGoPrevious ? -1 : 0, Media.isPlaying ? 1 : 2, Media.available ? -1 : 3, Media.canGoNext ? -1 : 4]
                onActivated: index => [Media.previous, Media.playPause, Media.playPause, Media.stop, Media.next][index]()
            }

            SkinButton {
                x: 107
                y: 33
                art: root.art + "next"
                tip: Strings.tr("skin.eye")
                onClicked: Settings.media.skinScreen = root.eyes[(root.eyes.indexOf(root.eye) + 1) % root.eyes.length]
            }

            SkinButton {
                x: 106
                y: 200
                art: root.art + "full"
                tip: Strings.tr("skin.full")
                onClicked: root.visualiserRequested()
            }

            SkinButtonGroup {
                x: 184
                y: -3
                art: root.art + "window"
                map: Cerulean.groups["window"]
                onActivated: InfoPanel.close()
            }
        }

        // --- seek, with the track written inside it ---------------------------
        Item {
            id: seek

            property bool dragging: false
            property real dragged: 0
            readonly property real progress: Media.length > 0 ? Math.max(0, Math.min(1, dragging ? dragged : Media.position / Media.length)) : 0

            z: 4
            x: 40
            y: canvas.at(140)
            width: 159
            height: 32

            Piece {
                piece: "seek"
            }

            Item {
                width: 8 + (parent.width - 16) * seek.progress
                height: parent.height
                clip: true

                Piece {
                    piece: "seek-fill"
                }
            }

            Item {
                x: 8
                y: 9
                width: 106
                height: 14
                clip: true

                MarqueeText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    text: Media.available ? [Media.artist, Media.title].filter(t => t).join(" -- ") : Strings.tr("media.nothing")
                    color: "#050001"
                    font.family: "Verdana"
                    font.pixelSize: 9
                }
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                visible: Media.available
                text: Media.clock(seek.progress * Media.length)
                color: "#050001"
                font.family: "Verdana"
                font.pixelSize: 9
            }

            Piece {
                x: 3 + seek.progress * (parent.width - 16)
                piece: "seek-thumb"
            }

            MouseArea {
                anchors.fill: parent
                enabled: Media.length > 0 && Media.canSeek
                cursorShape: Qt.PointingHandCursor

                function follow(x) {
                    seek.dragged = Math.max(0, Math.min(1, (x - 8) / (seek.width - 16)));
                }

                onPressed: mouse => {
                    follow(mouse.x);
                    seek.dragging = true;
                }
                onPositionChanged: mouse => follow(mouse.x)
                onReleased: {
                    Media.seek(seek.dragged * Media.length);
                    seek.dragging = false;
                }
                onCanceled: seek.dragging = false
            }
        }
    }
}
