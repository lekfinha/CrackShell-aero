import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.widgets

// MediaFullscreen
// ---------------
// The media tab's two full-screen views, in one window because they are the
// same window: screen-covering, exclusive keyboard focus for Escape, click
// anywhere to leave. Only what's drawn inside differs.
//
//   "visualizer" — the MilkDrop capture blown up to the whole screen, with
//                  the track printed in the bottom-right corner.
//   "artwork"    — the cover on its own over a dimmed desktop.
//
// `mode` is driven by the tab and cleared through `dismissed`, never written
// here: assigning to it from inside would break the caller's binding.
PanelWindow {
    id: root

    // "" | "visualizer" | "artwork"
    property string mode: ""

    signal dismissed

    visible: root.mode !== ""
    color: "transparent"

    // Same first-screen assumption PowerOverlay makes.
    screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "mediaFullscreen"
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // The info panel underneath holds exclusive focus too, so this has to
    // claim it the moment the window is mapped or Escape never arrives here.
    onVisibleChanged: if (visible)
        content.forceActiveFocus()

    FocusScope {
        id: content

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: root.dismissed()
        Keys.onPressed: event => {
            if (event.key === Qt.Key_F11)
                root.dismissed();
        }

        // Opaque behind the capture, veiled behind the cover: the point of
        // the artwork view is the cover over your desktop, not over black.
        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: root.mode === "artwork" ? 0.85 : 1
        }

        // Same cover-crop as the card. Here it's normally a no-op — the
        // engine renders at this screen's shape — but it keeps the view
        // honest if the engine is still up at a previous monitor's
        // aspect, or on a second screen.
        VisualizerView {
            anchors.fill: parent
            visible: root.mode === "visualizer" && Visualizer.available
            active: root.visible && root.mode === "visualizer"
        }

        // --- the words, down the left quarter --------------------------
        //
        // A quarter of whatever the screen is, so it reads the same on
        // 16:9 and on an ultrawide. Only over the visualisation: the
        // artwork view is one picture and nothing else.
        //
        // Not tied to the side panel's button: the click that opens this
        // view is the same click that dismisses that popup, so reading
        // its state here would mean the column never appeared. If there
        // are words for the song, they're here.
        Item {
            visible: root.mode === "visualizer" && Lyrics.available

            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
            }
            width: parent.width * 0.25

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0.0
                        color: Qt.rgba(0, 0, 0, 0.55)
                    }
                    GradientStop {
                        position: 1.0
                        color: "transparent"
                    }
                }
            }

            LyricsPanel {
                anchors.fill: parent
                anchors.margins: 24
                fontSize: 18
                textColor: "white"
                dimColor: Qt.rgba(1, 1, 1, 0.5)
                accentColor: "white"
            }
        }

        // --- artwork view ---------------------------------------------
        Image {
            anchors.centerIn: parent
            visible: root.mode === "artwork"
            // Short of the edges on purpose — a cover bleeding off the
            // screen stops reading as a picture of a sleeve.
            width: Math.min(parent.width, parent.height) * 0.9
            height: width
            asynchronous: true
            source: Media.artUrlLarge
            fillMode: Image.PreserveAspectFit
        }

        // --- the track, in the corner of the visualisation --------------
        //
        // Cover hard in the corner, words to its left: the cover is the
        // fixed point, so the block reads the same whatever the title's
        // length. The other way round, the cover drifted inward by
        // however much room the text wasn't using.
        Row {
            visible: root.mode === "visualizer" && Media.available
            spacing: 16

            anchors {
                right: parent.right
                bottom: parent.bottom
                margins: 48
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                // Shadowed rather than put on a plate: a preset can be any
                // colour at all behind this, and a panel in the corner
                // would be the one thing on screen that isn't the music.
                //
                // Width is the text's own, capped — so the column ends
                // against the cover instead of reserving room it may not
                // need.
                component CornerText: Text {
                    color: "white"
                    style: Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.8)
                    width: Math.min(implicitWidth, 620)
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignRight
                }

                CornerText {
                    anchors.right: parent.right
                    text: Media.title || Strings.tr("media.unknownTitle")
                    font.pixelSize: 26
                    font.bold: true
                }

                CornerText {
                    anchors.right: parent.right
                    text: Media.artist || Strings.tr("media.unknownArtist")
                    font.pixelSize: 20
                }

                CornerText {
                    anchors.right: parent.right
                    text: Media.album || ""
                    visible: text.length > 0
                    font.pixelSize: 16
                    opacity: 0.85
                }
            }

            Image {
                visible: Media.artUrl.length > 0
                width: 112
                height: 112
                asynchronous: true
                source: Media.artUrlLarge
                sourceSize.width: 224
                fillMode: Image.PreserveAspectCrop
            }
        }

        // Last, so it sits over everything: there is nothing to click in
        // here, and both views leave the same way.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: root.dismissed()
        }
    }
}
