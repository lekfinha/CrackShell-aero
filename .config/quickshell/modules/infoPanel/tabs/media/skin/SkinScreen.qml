import QtQuick
import qs.services

// A skin's screen: the spectrum, mirrored about the middle, or the cover.
// It's a plain rectangle meant to sit under the skin's own art, whose hole
// gives it its shape; `round` keeps the bars inside a circle.
Rectangle {
    id: root

    // "spectrum", "cover", or anything else for neither.
    property string mode: "spectrum"
    property bool round: true
    property int pitch: 5
    property color light: "#9fd0ff"
    property color dark: "#1f6bff"

    readonly property int count: Math.floor((width + 1) / pitch / 2) * 2 - 1
    readonly property int middle: (count - 1) / 2

    color: "black"
    radius: round ? width / 2 : 0
    clip: true

    Row {
        visible: root.mode === "spectrum"
        spacing: 1
        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height

        Repeater {
            model: root.count

            Rectangle {
                required property int index

                readonly property int away: Math.abs(index - root.middle)
                readonly property real level: Math.min(1, Cava.bars[Math.floor(away * (Cava.barCount - 1) / root.middle)] ?? 0)
                readonly property real room: root.round ? 2 * Math.sqrt(Math.max(0, Math.pow(root.width / 2 - 2, 2) - Math.pow(away * root.pitch, 2))) : root.height - 6

                y: root.round ? (root.height - height) / 2 : root.height - height
                width: root.pitch - 1
                height: Math.max(2, level * room)
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: root.light
                    }
                    GradientStop {
                        position: 0.5
                        color: root.dark
                    }
                    GradientStop {
                        position: 1
                        color: root.round ? root.light : root.dark
                    }
                }

                Behavior on height {
                    NumberAnimation {
                        duration: 90
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }
    }

    Image {
        anchors.fill: parent
        visible: root.mode === "cover"
        source: visible ? Media.artUrlLarge : ""
        sourceSize.width: root.width * 3
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
    }
}
