import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services
import qs.widgets

// A brushed-metal knob, 0 dB at the top. Dragged up and down rather than
// around, the wheel moves it half a dB, a double click puts it back at 0.
Row {
    id: root

    property string label: ""
    property real value: 0
    property real limit: 12
    signal moved(real value)

    readonly property real angle: root.value / root.limit * 135

    function _move(to) {
        root.moved(Math.max(-root.limit, Math.min(root.limit, to)));
    }

    spacing: 8

    Item {
        width: 54
        height: 54

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            component Arc: ShapePath {
                id: arc
                property alias start: path.startAngle
                property alias sweep: path.sweepAngle
                strokeWidth: 4
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    id: path
                    centerX: 27
                    centerY: 27
                    radiusX: 24
                    radiusY: 24
                }
            }

            Arc {
                strokeColor: MediaColors.md3.surface_container_highest
                start: 135
                sweep: 270
            }
            Arc {
                strokeColor: root.value === 0 ? "transparent" : MediaColors.md3.primary
                start: -90
                sweep: root.angle
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 38
            height: 38
            radius: 19
            border.width: 1
            border.color: "#80000000"
            gradient: Gradient {
                GradientStop { position: 0; color: "#fdfdfd" }
                GradientStop { position: 0.48; color: "#c9ced4" }
                GradientStop { position: 0.52; color: "#a4abb4" }
                GradientStop { position: 1; color: "#dfe4ea" }
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 5
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: "#b4bac2" }
                    GradientStop { position: 1; color: "#f4f6f8" }
                }
            }

            Item {
                anchors.fill: parent
                rotation: root.angle

                Rectangle {
                    x: (parent.width - width) / 2
                    y: 4
                    width: 4
                    height: 11
                    radius: 2
                    color: Qt.darker(MediaColors.md3.primary, 1.3)
                    border.width: 1
                    border.color: "#60000000"
                }
            }
        }

        MouseArea {
            property real from
            property real fromY

            anchors.fill: parent
            cursorShape: Qt.SizeVerCursor
            preventStealing: true
            onPressed: mouse => {
                from = root.value;
                fromY = mouse.y;
            }
            onPositionChanged: mouse => root._move(from + (fromY - mouse.y) / 100 * root.limit)
            onDoubleClicked: root._move(0)
            onWheel: wheel => root._move(root.value + (wheel.angleDelta.y > 0 ? 0.5 : -0.5))
        }
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            text: root.label
            color: MediaColors.md3.on_surface
            font.pixelSize: 12
        }
        Text {
            text: (root.value > 0 ? "+" : "") + root.value + " dB"
            color: MediaColors.md3.on_surface_variant
            font.pixelSize: 11
        }
    }
}
