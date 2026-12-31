import QtQuick
import qs.config

// The Clip Collector gadget's board: wood, a sheet of paper, and the metal
// clip over the top of it. With the gadget skins off, just its content.
Item {
    id: root

    default property alias content: holder.data

    readonly property bool gadget: Skins.gadgetTools

    implicitWidth: holder.width + (root.gadget ? 48 : 0)
    implicitHeight: holder.height + (root.gadget ? 126 : 0)

    // The clip is its own piece: the wood stretches to fit, it doesn't.
    BorderImage {
        anchors.fill: parent
        anchors.topMargin: 44
        visible: root.gadget
        source: visible ? Skins.assets + "gadgets/clipboard.png" : ""
        border {
            left: 40
            right: 40
            top: 40
            bottom: 40
        }
    }

    Image {
        visible: root.gadget
        x: 14
        y: 74
        width: parent.width - 28
        height: parent.height - y - 18
        source: visible ? Skins.assets + "gadgets/paper.png" : ""
        smooth: true
    }

    Image {
        visible: root.gadget
        anchors.horizontalCenter: parent.horizontalCenter
        source: visible ? Skins.assets + "gadgets/clip.png" : ""
    }

    Item {
        id: holder
        x: root.gadget ? 24 : 0
        y: root.gadget ? 98 : 0
        width: childrenRect.width
        height: childrenRect.height
    }
}
