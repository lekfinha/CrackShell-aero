import QtQuick

// The frame Half-Life 2 puts around its other windows: eight pieces, the
// straight ones tiled. `tools` are the three buttons in its corner.
Item {
    id: root

    property string art: ""
    property alias tools: tools
    default property alias content: inner.data

    component Piece: Image {
        property string piece: ""
        source: root.art + "frame-" + piece + ".png"
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        smooth: true
    }

    // Clicks on the frame are the frame's.
    MouseArea {
        anchors.fill: parent
    }

    Piece {
        x: 86
        width: root.width - 296 - x
        piece: "top-s"
    }
    Piece {
        y: 77
        height: root.height - 89 - y
        piece: "left-s"
    }
    Piece {
        x: root.width - 315
        y: 77
        height: root.height - 121 - y
        piece: "right-s"
    }
    Piece {
        x: 78
        y: root.height - 121
        width: root.width - 98 - x
        piece: "bot-s"
    }
    Piece {
        piece: "top-left"
    }
    Piece {
        x: root.width - 296
        piece: "top-right"
    }
    Piece {
        y: root.height - 89
        piece: "bot-left"
    }
    Piece {
        x: root.width - 98
        y: root.height - 121
        piece: "bot-right"
    }

    Rectangle {
        id: inner
        x: 33
        y: 46
        width: root.width - 65
        height: root.height - 83
        color: "black"
    }

    SkinButtonGroup {
        id: tools
        x: root.width - 78
        y: 5
    }
}
