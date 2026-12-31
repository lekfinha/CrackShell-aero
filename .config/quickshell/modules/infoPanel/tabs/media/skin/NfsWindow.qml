import QtQuick

// The frame of Need for Speed's other windows, in the paint the player is
// wearing. `recesses` is how many buttons its corner has room for.
Item {
    id: root

    property string art: ""
    property int paint: 1
    property int recesses: 2
    default property alias content: inner.data

    component Piece: Image {
        property string piece: ""
        source: root.art + "frame-" + root.paint + "-" + piece + ".png"
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        smooth: true
    }

    width: 353
    height: 199

    MouseArea {
        anchors.fill: parent
    }

    Rectangle {
        x: 34
        y: 37
        width: root.width - 68
        height: root.height - 67
        color: "black"
    }

    Piece {
        x: 177
        width: root.width - 164 - x
        piece: "top-s"
    }
    Piece {
        y: 61
        height: root.height - 57 - y
        piece: "left-s"
    }
    Piece {
        x: root.width - 164
        y: 61
        height: root.height - 57 - y
        piece: "right-s"
    }
    Piece {
        x: 177
        y: root.height - 60
        width: root.width - 164 - x
        piece: "bot-s"
    }
    Piece {
        piece: "top-left"
    }
    Piece {
        x: root.width - 164
        piece: "top-right-" + root.recesses
    }
    Piece {
        y: root.height - 57
        piece: "bot-left"
    }
    Piece {
        x: root.width - 164
        y: root.height - 57
        piece: "bot-right"
    }

    Item {
        id: inner
        anchors.fill: parent
    }
}
