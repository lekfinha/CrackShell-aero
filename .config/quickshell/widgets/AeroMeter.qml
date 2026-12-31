import QtQuick

// The task manager's level meter: two columns of green segments in a black
// well, with the figure underneath.
Rectangle {
    id: root

    property real value: 0 // 0-100
    property string text: Math.round(value) + " %"
    property color lit: "#35ff4a"

    color: "#020a04"
    radius: 3
    border.width: 1
    border.color: "#80000000"

    readonly property int rows: Math.max(1, Math.floor((height - 30) / 4))

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 7
        spacing: 1

        Repeater {
            model: 2

            Column {
                spacing: 1

                Repeater {
                    model: root.rows

                    Rectangle {
                        required property int index
                        width: Math.min(24, root.width / 3)
                        height: 3
                        readonly property bool on: (root.rows - index) / root.rows * 100 <= Math.max(root.value, root.value > 0 ? 100 / root.rows : 0) + 0.01
                        color: on ? root.lit : Qt.rgba(root.lit.r * 0.25, root.lit.g * 0.25, root.lit.b * 0.25, 1)
                    }
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 5
        text: root.text
        color: root.lit
        font.pixelSize: 11
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        anchors.bottomMargin: parent.height * 0.55
        topLeftRadius: 3
        topRightRadius: 3
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#30ffffff"
            }
            GradientStop {
                position: 1
                color: "#08ffffff"
            }
        }
    }
}
