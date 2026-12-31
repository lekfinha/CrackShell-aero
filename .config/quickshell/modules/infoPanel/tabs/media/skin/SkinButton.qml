import QtQuick
import qs.widgets

// A button out of a WMP skin: three bitmaps, `<art>-default.png`, `-hover`
// and `-down`, at the size they were drawn.
Item {
    id: root

    property string art: ""
    property string tip: ""
    // Stays pressed in.
    property bool held: false
    // How far past the art it still takes the mouse, for the tiny ones.
    property int slack: 0
    readonly property bool hovered: area.containsMouse

    signal clicked

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight

    Image {
        id: face
        source: root.art + (area.pressed || root.held ? "-down" : area.containsMouse ? "-hover" : "-default") + ".png"
        smooth: true
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -root.slack
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Tooltip {
        target: root
        text: root.tip
    }
}
