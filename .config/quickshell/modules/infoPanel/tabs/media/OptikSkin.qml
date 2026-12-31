import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.modules.infoPanel
import "skin"
import "skin/optik.js" as Optik

// OptikSkin
// ---------
// Media Player's ring of eyeballs, 2000. The big one in the middle looks
// around while nothing plays and is the screen when something does. The
// drawer with the seek bar, the equaliser and the playlist comes out to the
// left. Coordinates are the .wms's.
Item {
    id: root

    readonly property string art: Quickshell.shellDir + "/assets/icons/optik/"

    signal visualiserRequested

    readonly property string pane: Settings.media.skinPane
    readonly property var screens: ["spectrum", "cover", "iris"]
    readonly property string screen: !Media.isPlaying && Settings.media.skinScreen === "spectrum" ? "iris" : Settings.media.skinScreen

    property real opened: root.pane ? 1 : 0
    Behavior on opened {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    function show(pane) {
        Settings.media.skinPane = root.pane === pane ? "" : pane;
    }

    component Label: Text {
        color: "white"
        font.family: "Verdana"
        font.pixelSize: 10
    }

    Item {
        anchors.centerIn: parent
        width: 288 + 158 * root.opened
        height: 286 + 92 * root.opened
        scale: InfoPanel.skinArt?.scale ?? 1

        Item {
            id: eyes

            x: 158 * root.opened
            width: 288
            height: 286

            SkinScreen {
                id: screen
                x: 92
                y: 63
                width: 130
                height: 130
                pitch: 6
                mode: root.screen

                SkinFrames {
                    id: iris
                    x: 1
                    y: 1
                    visible: root.screen === "iris"
                    art: root.art + "iris"
                    count: Optik.strips["iris"]

                    // A look around, then a rest.
                    SequentialAnimation on frame {
                        running: iris.visible && InfoPanel.panelOpen && InfoPanel.currentTab.id === "media"
                        loops: Animation.Infinite
                        NumberAnimation {
                            from: 0
                            to: iris.count - 1
                            duration: 1200
                        }
                        PauseAnimation {
                            duration: 1800
                        }
                    }
                }
            }

            Image {
                source: root.art + "body.png"
                smooth: true
            }

            MouseArea {
                x: 100
                y: 70
                width: 114
                height: 114
                cursorShape: Qt.PointingHandCursor
                onClicked: root.visualiserRequested()
            }

            SkinButtonGroup {
                x: 159
                y: 10
                art: root.art + "window"
                map: Optik.groups["window"]
                onActivated: InfoPanel.close()
            }

            // Tiny, so they take clicks from further out.
            SkinButton {
                x: 84
                y: 98
                slack: 4
                visible: Media.canGoPrevious
                art: root.art + "previous"
                onClicked: Media.previous()
            }
            SkinButton {
                x: 78
                y: 116
                slack: 4
                visible: !Media.isPlaying
                art: root.art + "play"
                onClicked: Media.playPause()
            }
            SkinButton {
                x: 77
                y: 137
                slack: 4
                visible: Media.isPlaying
                art: root.art + "pause"
                onClicked: Media.playPause()
            }
            SkinButton {
                x: 80
                y: 155
                slack: 4
                visible: Media.available
                art: root.art + "stop"
                onClicked: Media.stop()
            }
            SkinButton {
                x: 92
                y: 169
                slack: 4
                visible: Media.canGoNext
                art: root.art + "next"
                onClicked: Media.next()
            }

            SkinButton {
                x: 41
                y: 17
                art: root.art + "screen"
                tip: Strings.tr("skin.eye")
                onClicked: Settings.media.skinScreen = root.screens[(root.screens.indexOf(Settings.media.skinScreen) + 1) % root.screens.length]
            }

            SkinButton {
                x: 43
                y: 59
                art: root.art + "full"
                tip: Strings.tr("skin.full")
                onClicked: root.visualiserRequested()
            }

            SkinButton {
                x: 51
                y: 227
                held: root.pane === "equalizer"
                art: root.art + "equalizer"
                tip: Strings.tr("eq.title")
                onClicked: root.show("equalizer")
            }

            SkinButton {
                x: 79
                y: 241
                held: root.pane === "playlist"
                art: root.art + "playlist"
                tip: Strings.tr("skin.playlist")
                onClicked: root.show("playlist")
            }

            SkinSlider {
                x: 71
                y: 217
                width: 49
                height: 17
                cap: 3
                art: root.art + "volume"
                value: Audio.volume
                onMoved: value => Audio.setVolume(value)
            }

            SkinTitle {
                x: 70
                y: 198
                width: 118
                separator: " -- "
                color: "white"
                font.family: "Verdana"
                font.pixelSize: 10
            }

            Label {
                x: 190
                y: 198
                width: 36
                horizontalAlignment: Text.AlignRight
                visible: Media.available
                text: Media.clock(Media.position)
            }
        }

        Image {
            y: 208 - 92 * (1 - root.opened)
            visible: root.opened > 0
            opacity: root.opened
            source: root.art + "drawer.png"
            smooth: true

            MouseArea {
                anchors.fill: parent
            }

            SkinButton {
                x: 4
                y: 3
                slack: 2
                art: root.art + "close"
                onClicked: Settings.media.skinPane = ""
            }

            SkinEqualizer {
                x: 22
                y: 16
                width: 171
                height: 139
                visible: root.pane === "equalizer"
                art: root.art
                ink: "#EEEEEE"
                linkColor: "#EEEEEE"
                linkHoverColor: "#9fd0ff"
            }

            SkinPlaylist {
                x: 14
                y: 16
                width: 187
                height: 139
                visible: root.pane === "playlist" && InfoPanel.panelOpen
                ink: "#EEEEEE"
                faintInk: "#b8c6e8"
                headingColor: "white"
                currentColor: "#22335f"
                hoverColor: "#5a74b0"
            }

            SkinSeek {
                x: 10
                y: 157
                width: 195
                height: 13
                art: root.art + "seek"
            }
        }
    }
}
