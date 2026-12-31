import QtQuick

// WMP's customSlider: a slider of any shape, drawn once per position, with a
// map (two hex digits a pixel) of what value is under the mouse.
SkinFrames {
    id: root

    property var map: []
    // 0..1
    property real value: 0
    property bool interactive: true
    readonly property bool dragging: area.pressed

    // While it's dragged, and once when it's let go.
    signal moved(real value)
    signal released(real value)

    // -1 off the shape.
    function valueAt(x, y) {
        const hex = (root.map[Math.floor(y)] ?? "").substr(Math.floor(x) * 2, 2);
        return hex.length < 2 || hex === ".." ? -1 : parseInt(hex, 16) / 255;
    }

    frame: Math.round(value * (count - 1))

    MouseArea {
        id: area

        property real last: 0

        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor

        containmentMask: QtObject {
            function contains(point: point): bool {
                return area.pressed || root.valueAt(point.x, point.y) >= 0;
            }
        }

        function follow(mouse) {
            const v = root.valueAt(mouse.x, mouse.y);
            if (v < 0)
                return;
            last = v;
            root.moved(v);
        }

        onPressed: mouse => follow(mouse)
        onPositionChanged: mouse => follow(mouse)
        onReleased: root.released(last)
        onWheel: wheel => {
            const v = Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.03 : -0.03)));
            root.moved(v);
            root.released(v);
        }
    }
}
