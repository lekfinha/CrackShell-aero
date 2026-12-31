import QtQuick

// One frame out of a strip of them laid side by side.
Item {
    id: root

    property string art: ""
    property int count: 1
    property int frame: 0

    implicitWidth: strip.implicitWidth / count
    implicitHeight: strip.implicitHeight
    clip: true

    Image {
        id: strip
        x: -Math.max(0, Math.min(root.count - 1, root.frame)) * root.implicitWidth
        source: root.art + ".png"
        smooth: true
    }
}
