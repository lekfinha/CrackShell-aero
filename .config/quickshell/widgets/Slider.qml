import QtQuick

import qs.config

// Slider
// ------
// Horizontal 0-100 slider drawn as the stepped "cone" meter from the
// Windows 7 volume gadget: a row of bars growing left to right, lit up
// to the value. Same drag contract as the flat slider it replaced.
//
// Re-skinned in place rather than forked into a variant: Slider.qml's
// only two users are the control panel's volume and brightness rows,
// which both wanted the new look, so a variant would have been an
// abstraction with no second implementation. (VerticalSlider is a
// separate component and is untouched.)
//
// The bars are drawn, not bitmapped. The gadget's art
// (volume-control/x/vol.png, 102x30) measures as an exactly linear
// ramp — 13 bars, 6px wide on an 8px pitch, bottom-aligned, heights
// 6..30 by 2 — so the geometry below reproduces it pixel for pixel
// while scaling cleanly to whatever width the row gives us. The PNG
// is 102px wide and would have had to smear or tile to fill a ~180px
// row; Rectangles also tint straight from the theme instead of
// needing a ColorOverlay pass per state.
//
// Follows the same one-way-binding contract as SidebarBase/
// DismissablePopup: this widget never writes to `value` itself, only
// emits `moved(newValue)` — the caller owns the backing property (e.g.
// Audio.volume) and updates it in response. Same reasoning as
// DismissablePopup never touching `open` directly: a binding like
// `value: Audio.volume` would silently die the instant this component
// assigned to `value` itself.
//
// Usage:
//   Slider {
//       value: Audio.volume
//       onMoved: newValue => Audio.setVolume(newValue)
//   }

Item {
    id: root

    property real value: 0 // 0-100, caller-owned — see contract above

    // Straight off the gadget's art: 13 bars, the shortest a fifth of
    // full height, each one 6/8 of its pitch wide.
    property int bars: 13
    property real shortestBar: 0.2
    property real barWidthRatio: 0.75

    property color trackColor: Qt.rgba(Colors.md3.on_surface_variant.r, Colors.md3.on_surface_variant.g, Colors.md3.on_surface_variant.b, 0.22)
    property color fillColor: Colors.md3.primary

    // Exposed for callers that want to react to hover, not just this
    // widget internally.
    readonly property bool hovered: mouseArea.containsMouse || mouseArea.pressed

    signal moved(real newValue)

    implicitHeight: 20

    readonly property real ratio: Math.max(0, Math.min(1, value / 100))

    // No handle to inset for any more, so the whole width maps to the
    // range: the far left edge is 0 and the far right is 100, with no
    // dead zone at either end.
    function ratioFromX(x) {
        if (width <= 0)
            return 0;
        return Math.max(0, Math.min(1, x / width));
    }

    Repeater {
        model: root.bars

        Rectangle {
            required property int index

            readonly property real pitch: root.width / root.bars

            // Lit when the fill has reached this bar's left edge, which
            // is what clipping the gadget's lit image to the value would
            // have done. So 0% lights nothing and any value above zero
            // lights at least the first bar.
            readonly property bool lit: index / root.bars < root.ratio

            x: index * pitch
            y: root.height - height
            width: Math.max(1, pitch * root.barWidthRatio)
            height: root.height * (root.shortestBar + (1 - root.shortestBar) * (index / (root.bars - 1)))
            color: lit ? root.fillColor : root.trackColor

            Behavior on color {
                ColorAnimation {
                    duration: 80
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: mouse => root.moved(root.ratioFromX(mouse.x) * 100)
        onPositionChanged: mouse => {
            if (pressed)
                root.moved(root.ratioFromX(mouse.x) * 100);
        }
    }
}
