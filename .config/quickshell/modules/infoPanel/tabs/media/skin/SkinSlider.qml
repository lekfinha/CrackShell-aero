import QtQuick

// A slider out of a WMP skin, for either direction: `<art>.png` is the
// groove, its middle tiled out to length between two `cap`-sized ends (the
// .wms's borderSize), and `<art>-thumb.png` rides on it.
//
// Unlike widgets/VerticalSlider this never holds a value of its own: it says
// where it was dragged and shows whatever it's told.
Item {
    id: root

    property string art: ""
    property bool vertical: false
    property int cap: 7
    // The art is the lit part, drawn only up to the thumb; the groove is
    // already in the picture underneath.
    property bool filled: false

    property real value: 0
    property real min: 0
    property real max: 100
    // Where a double click goes; NaN for nowhere.
    property real home: NaN
    property real wheelStep: (max - min) / 50

    // How far past its edges, sideways, it still takes the mouse.
    property int slack: 0

    readonly property bool active: area.containsMouse || area.pressed
    readonly property bool pressed: area.pressed

    signal moved(real value)
    signal released

    readonly property real _progress: Math.max(0, Math.min(1, (value - min) / (max - min)))
    readonly property real _travel: vertical ? height - thumb.height : width - thumb.width

    implicitWidth: groove.implicitWidth
    implicitHeight: groove.implicitHeight

    Item {
        readonly property real reach: root.vertical ? root.height - thumb.y - thumb.height / 2 : thumb.x + thumb.width / 2

        clip: root.filled
        width: root.vertical || !root.filled ? root.width : reach
        height: root.vertical && root.filled ? reach : root.height
        anchors.bottom: parent.bottom

        BorderImage {
            id: groove
            anchors.bottom: parent.bottom
            width: root.width
            height: root.height
            source: root.art + ".png"
            horizontalTileMode: BorderImage.Repeat
            verticalTileMode: BorderImage.Repeat
            border {
                left: root.vertical ? 0 : root.cap
                right: root.vertical ? 0 : root.cap
                top: root.vertical ? root.cap : 0
                bottom: root.vertical ? root.cap : 0
            }
        }
    }

    Image {
        id: thumb
        x: root.vertical ? (root.width - width) / 2 : root._progress * root._travel
        y: root.vertical ? (1 - root._progress) * root._travel : (root.height - height) / 2
        source: root.art + "-thumb.png"
        smooth: true
    }

    MouseArea {
        id: area
        anchors {
            fill: parent
            topMargin: root.vertical ? 0 : -root.slack
            bottomMargin: root.vertical ? 0 : -root.slack
            leftMargin: root.vertical ? -root.slack : 0
            rightMargin: root.vertical ? -root.slack : 0
        }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function at(mouse) {
            const along = root.vertical ? 1 - (mouse.y - thumb.height / 2) / root._travel : (mouse.x - thumb.width / 2) / root._travel;
            return root.min + Math.max(0, Math.min(1, along)) * (root.max - root.min);
        }

        onPressed: mouse => root.moved(at(mouse))
        onPositionChanged: mouse => {
            if (pressed)
                root.moved(at(mouse));
        }
        onReleased: root.released()
        onDoubleClicked: if (!isNaN(root.home))
            root.moved(root.home)
        onWheel: wheel => root.moved(Math.max(root.min, Math.min(root.max, root.value + (wheel.angleDelta.y > 0 ? root.wheelStep : -root.wheelStep))))
    }
}
