import QtQuick

import qs.config

// The Windows 7 push button: glossy, bordered, glows under the pointer.
Gloss {
    id: root

    property string text: ""
    property string iconName: ""
    // The one the dialog wants you to press.
    property bool primary: false
    property bool checked: false
    property real fontSize: 12
    readonly property bool hovered: area.containsMouse

    signal clicked

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 28
    radius: 5
    sunken: area.pressed || checked
    opacity: enabled ? 1 : 0.45
    color: primary || checked ? Colors.md3.primary_container : hovered ? Colors.md3.surface_container_highest : Colors.md3.surface_container_high
    border.width: 1
    border.color: hovered || primary || checked ? Colors.md3.primary : Colors.md3.outline_variant

    // The glow that rises from the bottom edge.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: root.radius - 1
        opacity: root.hovered ? 0.45 : 0
        gradient: Gradient {
            GradientStop {
                position: 0.45
                color: "transparent"
            }
            GradientStop {
                position: 1
                color: Colors.md3.primary
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 160
            }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.iconName.length > 0
            name: root.iconName
            size: 16
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text.length > 0
            text: root.text
            color: root.primary || root.checked ? Colors.md3.on_primary_container : Colors.md3.on_surface
            font.pixelSize: root.fontSize
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
