import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.modules.infoPanel
import "skin"
import "skin/goo.js" as Goo

// GooSkin
// -------
// Media Player's green slime, 2000, in its two sizes. Coordinates are the
// .wms's. It never had an equaliser or a playlist of its own: the tab's side
// buttons are for that.
Item {
    id: root

    readonly property string art: Quickshell.shellDir + "/assets/icons/goo/"
    readonly property color ink: "#48E163"
    readonly property bool small: Settings.media.gooSmall
    readonly property string screen: Settings.media.skinScreen === "cover" ? "cover" : "spectrum"

    signal visualiserRequested

    function press(index) {
        [Media.playPause, Media.playPause, Media.stop, InfoPanel.close, () => Settings.media.gooSmall = !root.small, InfoPanel.close, root.visualiserRequested][index]();
    }

    readonly property var tips: ["", "", "", "", Strings.tr("skin.size"), "", Strings.tr("skin.full")]

    component Piece: Image {
        property string piece: ""
        source: root.art + piece + ".png"
        smooth: true
    }

    component Screen: SkinScreen {
        mode: root.screen
        light: "#b9ffc0"
        dark: "#1fae3a"

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Settings.media.skinScreen = root.screen === "cover" ? "spectrum" : "cover"
        }
    }

    Item {
        anchors.centerIn: parent
        width: 324
        height: 253
        visible: !root.small
        scale: InfoPanel.skinArt?.scale ?? 1

        Screen {
            x: 141
            y: 157
            width: 65
            height: 65
        }

        Piece {
            piece: "body"
        }

        // The volume fills a crescent, bottom up.
        Item {
            id: volume

            x: 18
            y: 30
            width: 52
            height: 75

            Piece {
                piece: "volume"
            }

            Item {
                anchors.bottom: parent.bottom
                width: parent.width
                height: parent.height * Audio.volume / 100
                clip: true

                Piece {
                    anchors.bottom: parent.bottom
                    piece: "volume-fill"
                }
            }

            MouseArea {
                // The rest of the rectangle is slime.
                width: 26
                height: parent.height
                cursorShape: Qt.PointingHandCursor

                function follow(mouse) {
                    Audio.setVolume(Math.max(0, Math.min(1, 1 - mouse.y / height)) * 100);
                }

                onPressed: mouse => follow(mouse)
                onPositionChanged: mouse => follow(mouse)
                onWheel: wheel => Audio.setVolume(Math.max(0, Math.min(100, Audio.volume + (wheel.angleDelta.y > 0 ? 3 : -3))))
            }
        }

        SkinButtonGroup {
            x: 101
            y: 2
            art: root.art + "transport"
            map: Goo.groups["transport"]
            tips: root.tips
            onActivated: index => root.press(index)
        }

        Piece {
            x: 67
            y: 95
            piece: "display"

            SkinTitle {
                x: 17
                y: 6
                width: 125
                separator: " -- "
                color: root.ink
                font.family: "Verdana"
                font.pixelSize: 10
            }

            Text {
                x: 143
                y: 6
                width: 43
                horizontalAlignment: Text.AlignRight
                visible: Media.available
                text: Media.clock(seek.value * Media.length)
                color: root.ink
                font.family: "Verdana"
                font.pixelSize: 10
            }

            Image {
                x: 17
                y: 21
                width: 169
                fillMode: Image.TileHorizontally
                source: root.art + "seek.png"
            }

            SkinSeek {
                id: seek
                x: 17
                y: 21
                width: 169
                cap: 0
                slack: 5
                filled: true
                art: root.art + "seek-fill"
            }
        }

        SkinButton {
            x: 29
            y: 150
            art: root.art + "previous"
            onClicked: Media.previous()
        }

        SkinButton {
            x: 248
            y: 130
            art: root.art + "next"
            onClicked: Media.next()
        }
    }

    Item {
        anchors.centerIn: parent
        width: 163
        height: 114
        visible: root.small
        scale: InfoPanel.skinArt?.scale ?? 1

        Screen {
            x: 104
            y: 32
            width: 30
            height: 32
        }

        SkinButtonGroup {
            art: root.art + "small"
            map: Goo.groups["small"]
            tips: root.tips
            onActivated: index => root.press(index)
        }
    }
}
