import QtQuick
import QtQuick.Layouts

import qs.config

// How busy something is, 0-100: its name, a glossy bar and the figure.
RowLayout {
    id: root

    property string label: ""
    property real value: 0
    property color fill

    spacing: 6

    Text {
        Layout.preferredWidth: 36
        text: root.label
        color: Colors.md3.on_surface_variant
        font.pixelSize: 11
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 10
        radius: 3
        color: Qt.rgba(0, 0, 0, 0.35)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)

        Gloss {
            x: 1
            y: 1
            width: (parent.width - 2) * Math.max(0, Math.min(100, root.value)) / 100
            height: parent.height - 2
            visible: width >= 1
            radius: 2
            color: root.fill

            Behavior on width {
                NumberAnimation {
                    duration: 250
                }
            }
        }
    }

    Text {
        Layout.preferredWidth: 32
        text: Math.round(root.value) + "%"
        horizontalAlignment: Text.AlignRight
        color: Colors.md3.on_surface
        font.pixelSize: 11
    }
}
