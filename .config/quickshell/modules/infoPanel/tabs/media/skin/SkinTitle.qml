import QtQuick
import qs.config
import qs.services
import qs.widgets

// Artist and title on one line, scrolling when they don't fit. `centred`
// only means something while they do.
Item {
    id: root

    property bool centred: false
    property string separator: " - "
    property alias color: label.color
    property alias font: label.font

    implicitHeight: label.implicitHeight

    MarqueeText {
        id: label
        x: root.centred ? Math.max(0, (root.width - implicitWidth) / 2) : 0
        width: Math.min(root.width, implicitWidth)
        text: Media.available ? [Media.artist, Media.title].filter(t => t).join(root.separator) : Strings.tr("media.nothing")
    }
}
