import QtQuick
import qs.config

// A Windows 7 gadget's casing around whatever is put inside: the plate from
// assets/icons/gadgets/, stretched from its middle so its bevel keeps its
// size. With the gadget skins off it adds nothing at all, not even padding.
Item {
    id: root

    property string art: ""
    property int bevel: 8
    property real padding: 14

    readonly property real _pad: Skins.gadgetTools ? root.padding : 0

    default property alias content: holder.data

    implicitWidth: holder.childrenRect.width + root._pad * 2
    implicitHeight: holder.childrenRect.height + root._pad * 2

    BorderImage {
        anchors.fill: parent
        visible: Skins.gadgetTools
        source: visible ? Skins.assets + "gadgets/" + root.art + ".png" : ""
        border {
            left: root.bevel
            right: root.bevel
            top: root.bevel
            bottom: root.bevel
        }
    }

    Item {
        id: holder
        x: root._pad
        y: root._pad
        width: childrenRect.width
        height: childrenRect.height
    }
}
