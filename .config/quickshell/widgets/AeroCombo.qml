import QtQuick
import QtQuick.Controls.Basic

import qs.config

// Windows 7's drop-down list. Unlike Dropdown, which unfolds in place and
// pushes what is under it, this one opens over the page — so it can sit in a
// row with others. Needs a real window (AeroWindow), not a layer surface.
ComboBox {
    id: root

    property var options: [] // [{ value, label }]
    property var current: null

    signal selected(var newValue)

    model: options
    textRole: "label"
    currentIndex: options.findIndex(o => o.value === current)
    onActivated: index => root.selected(options[index].value)

    implicitWidth: 150
    implicitHeight: 26
    font.pixelSize: 12

    background: Gloss {
        radius: 4
        color: root.hovered || root.pressed ? Colors.md3.surface_container_highest : Colors.md3.surface_container_high
        border.width: 1
        border.color: root.hovered || root.activeFocus ? Colors.md3.primary : Colors.md3.outline_variant
    }

    contentItem: Text {
        leftPadding: 9
        text: root.displayText
        color: Colors.md3.on_surface
        font: root.font
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }

    indicator: Text {
        x: root.width - width - 8
        anchors.verticalCenter: parent.verticalCenter
        text: "▾"
        color: Colors.md3.on_surface_variant
        font.pixelSize: 13
    }

    delegate: ItemDelegate {
        id: item
        required property var modelData
        required property int index

        width: ListView.view.width
        height: 24
        highlighted: root.highlightedIndex === index
        contentItem: Text {
            leftPadding: 3
            text: item.modelData.label
            color: item.highlighted ? Colors.md3.on_primary_container : Colors.md3.on_surface
            font: root.font
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
        background: Gloss {
            radius: 3
            color: item.highlighted ? Colors.md3.primary_container : "transparent"
        }
    }

    popup: Popup {
        y: root.height
        width: root.width
        implicitHeight: Math.min(contentItem.implicitHeight + 6, 260)
        padding: 3
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            boundsBehavior: Flickable.StopAtBounds
        }
        background: Rectangle {
            radius: 4
            color: Colors.md3.surface_container
            border.width: 1
            border.color: Colors.md3.outline
        }
    }
}
