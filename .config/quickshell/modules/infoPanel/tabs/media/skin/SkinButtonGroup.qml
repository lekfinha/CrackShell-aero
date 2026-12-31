import QtQuick
import qs.widgets

// Several buttons painted as one picture, told apart by a map of any shape:
// `<art>-default.png` is all of them at rest, `<art>-<n>-hover.png` and
// `-down` one of them lit. `map` is that group's rows out of the .js that
// assets/icons/wmp-import.py writes.
//
// Only the mapped pixels take clicks; the rest of the rectangle lets them
// through to whatever is underneath.
Item {
    id: root

    property string art: ""
    property var map: []
    property var tips: []
    // Buttons that can't be pressed now, and ones that stay pressed in.
    property var dead: []
    property var held: []
    // Whether there's a `-<n>-disabled.png` to draw over the dead ones.
    property bool disabledArt: false
    readonly property int count: map.reduce((most, row) => Math.max(most, ...row.replace(/\./g, "0").split("").map(c => Number(c) + 1)), 0)

    signal activated(int index)

    function indexAt(x, y) {
        const c = root.map[Math.floor(y)]?.[Math.floor(x)] ?? ".";
        return c === "." || c === undefined ? -1 : Number(c);
    }

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight

    Image {
        id: face
        source: root.art + "-default.png"
        smooth: true
    }

    Repeater {
        model: root.count

        Image {
            required property int index

            readonly property bool isDead: root.dead.indexOf(index) >= 0
            readonly property bool lit: area.index === index && !isDead
            readonly property string look: isDead ? (root.disabledArt ? "disabled" : "") : (lit && area.pressed) || root.held.indexOf(index) >= 0 ? "down" : lit ? "hover" : ""

            source: look ? root.art + "-" + index + "-" + look + ".png" : ""
            smooth: true
        }
    }

    MouseArea {
        id: area

        property int index: -1

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: index >= 0 && root.dead.indexOf(index) < 0 ? Qt.PointingHandCursor : Qt.ArrowCursor

        containmentMask: QtObject {
            function contains(point: point): bool {
                return root.indexAt(point.x, point.y) >= 0;
            }
        }

        onPositionChanged: mouse => {
            if (!pressed)
                index = root.indexAt(mouse.x, mouse.y);
        }
        onEntered: index = root.indexAt(mouseX, mouseY)
        onExited: index = -1
        onClicked: mouse => {
            const hit = root.indexAt(mouse.x, mouse.y);
            if (hit >= 0 && root.dead.indexOf(hit) < 0)
                root.activated(hit);
        }
    }

    Item {
        id: tipTarget
        readonly property bool hovered: area.index >= 0
        anchors.fill: parent
        implicitHeight: root.implicitHeight
    }

    Tooltip {
        target: tipTarget
        text: root.tips[area.index] ?? ""
    }
}
