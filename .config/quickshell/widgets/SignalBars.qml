import QtQuick

import qs.config

// SignalBars
// ----------
// Signal strength as a staircase of horizontal bars, shortest at the
// bottom, rather than the usual vertical cone.
//
// Drawn rather than bitmapped. The Win7 Wifi Meter gadget this came from
// doesn't ship the bars as art either — its JavaScript draws them, and all
// the archive contains is an empty glass panel and some router icons. Three
// rectangles are less work than hunting for the picture, and they take the
// generated theme, which a PNG wouldn't.
//
// Unlit bars stay faintly visible so the meter reads as a meter at zero
// instead of disappearing.
Item {
    id: root

    // 0..1. Below zero means there's nothing to report — no link at all —
    // and every bar shows unlit.
    property real level: 0

    property int bars: 3
    property color color: Colors.md3.on_surface

    // How much of the width the shortest bar takes; the rest step up to
    // full width.
    property real shortest: 0.5

    property real barSpacing: Math.max(1, height * 0.12)

    implicitWidth: 16
    implicitHeight: 16

    Column {
        anchors.fill: parent
        spacing: root.barSpacing

        Repeater {
            model: root.bars

            Rectangle {
                required property int index

                // Repeater counts from the top, so the last one drawn is
                // the bottom bar — which is the shortest and the first to
                // light.
                readonly property int step: root.bars - 1 - index
                readonly property bool lit: root.level > 0 && root.level >= step / root.bars

                width: parent.width * (root.shortest + (1 - root.shortest) * (step / Math.max(1, root.bars - 1)))
                height: (parent.height - root.barSpacing * (root.bars - 1)) / root.bars
                radius: height * 0.35
                color: root.color
                opacity: lit ? 1 : 0.22

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }
                }
            }
        }
    }
}
