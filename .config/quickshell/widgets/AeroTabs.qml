import QtQuick

import qs.config

// The Windows 7 tab strip: the current tab stands taller and joins the page.
Row {
    id: root

    property var options: [] // [{ value, label }]
    property var value: null

    signal selected(var newValue)

    height: 28
    spacing: -1

    Repeater {
        model: root.options

        Gloss {
            id: tab

            required property var modelData
            readonly property bool current: modelData.value === root.value

            z: current ? 1 : 0
            anchors.bottom: parent.bottom
            width: label.implicitWidth + 24
            height: current ? 28 : 25
            topLeftRadius: 5
            topRightRadius: 5
            color: current ? Colors.md3.surface_container_highest : area.containsMouse ? Colors.md3.primary_container : Colors.md3.surface_container
            border.width: 1
            border.color: Colors.md3.outline_variant

            Text {
                id: label
                anchors.centerIn: parent
                text: tab.modelData.label
                color: tab.current ? Colors.md3.on_surface : Colors.md3.on_surface_variant
                font.pixelSize: 12
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.selected(tab.modelData.value)
            }
        }
    }
}
