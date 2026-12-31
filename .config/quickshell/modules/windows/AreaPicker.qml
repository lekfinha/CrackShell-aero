import QtQuick

import qs.config
import qs.widgets
import "../../services/tablet.js" as Map

// The rectangle that gets dragged in the tablet window, over whatever board it
// fills. It only proposes: the owner keeps `rect`.
Item {
    id: picker

    property var rect
    property real ratio: 0
    property string text: ""

    signal moved(var rect)
    signal dropped

    anchors.fill: parent

    Gloss {
        id: box
        x: picker.rect.x * picker.width
        y: picker.rect.y * picker.height
        width: picker.rect.w * picker.width
        height: picker.rect.h * picker.height
        radius: 3
        color: Qt.alpha(Colors.md3.primary_container, 0.62)
        border.width: 2
        border.color: Colors.md3.primary

        Text {
            anchors.centerIn: parent
            visible: implicitWidth < parent.width - 8
            text: picker.text
            color: "white"
            style: Text.Outline
            styleColor: "#a0000000"
            font.pixelSize: 11
        }

        Handle {
            mode: "move"
            anchors.fill: parent
            cursorShape: Qt.SizeAllCursor
        }

        Repeater {
            model: ["tl", "tr", "bl", "br"]

            Rectangle {
                id: corner
                required property string modelData
                x: modelData[1] === "l" ? -5 : box.width - 5
                y: modelData[0] === "t" ? -5 : box.height - 5
                width: 10
                height: 10
                radius: 5
                color: "white"
                border.width: 2
                border.color: Colors.md3.primary

                Handle {
                    mode: corner.modelData
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: mode === "tl" || mode === "br" ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                }
            }
        }
    }

    component Handle: MouseArea {
        property string mode
        property point from
        property var start

        // Measured on the board, which stays still, and always from
        // where the drag began — so hitting an edge and coming back
        // leaves the corner under the pointer.
        onPressed: mouse => {
            from = mapToItem(picker, mouse.x, mouse.y);
            start = picker.rect;
        }
        onPositionChanged: mouse => {
            const p = mapToItem(picker, mouse.x, mouse.y);
            picker.moved(Map.drag(start, mode, (p.x - from.x) / picker.width, (p.y - from.y) / picker.height, picker.ratio));
        }
        onReleased: picker.dropped()
    }
}
