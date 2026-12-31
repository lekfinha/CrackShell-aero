import QtQuick

import qs.config

// Windows 7 check box with its label.
Item {
    id: root

    property string text: ""
    property bool checked: false

    signal toggled(bool on)

    implicitWidth: label.x + label.implicitWidth
    implicitHeight: Math.max(18, label.implicitHeight)
    opacity: enabled ? 1 : 0.45

    Gloss {
        id: box
        anchors.verticalCenter: parent.verticalCenter
        width: 15
        height: 15
        radius: 3
        color: area.containsMouse ? Colors.md3.primary_container : Colors.md3.surface_container_highest
        border.width: 1
        border.color: area.containsMouse ? Colors.md3.primary : Colors.md3.outline

        Text {
            anchors.centerIn: parent
            visible: root.checked
            text: "✔"
            color: Colors.md3.primary
            font.pixelSize: 12
        }
    }

    Text {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        x: box.width + 7
        width: root.width > 0 ? root.width - x : implicitWidth
        text: root.text
        wrapMode: Text.WordWrap
        color: Colors.md3.on_surface
        font.pixelSize: 12
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
