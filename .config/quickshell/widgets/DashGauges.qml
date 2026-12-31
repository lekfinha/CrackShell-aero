import QtQuick
import Quickshell

import qs.widgets

// DashGauges
// ----------
// The car-dashboard pair from the "Classic Black CPU" Windows 7 gadget: a
// large CPU dial and a smaller MEM one, wired together by a braided cable.
//
// Every layer is the gadget's own art, composited the way the gadget did
// it — face, needles, hub, then the glass reflection on top. The needles
// are the only moving parts, rotated about their own centre rather than
// pre-rendered per angle.
//
// The geometry below is NOT eyeballed: positions, sizes and the
// percentage-to-angle mapping are lifted from the gadget's own cpu.js, so
// the needles track the printed scales exactly. Changing any of these
// numbers desynchronises a needle from the dial painted behind it.
//
// Both labels ("CPU", "MEM") are baked into face.png, which is why this
// widget is fixed to those two readings — see the gauge notes in the
// roadmap for what art a temperature or battery dial would need.
Item {
    id: root

    // 0-100. Clamped, so a bad reading parks the needle at an end stop
    // instead of spinning it off the dial.
    required property real cpuValue
    required property real memValue

    // The art's native size. Every layer except the needles is a full-frame
    // overlay at exactly these dimensions.
    implicitWidth: 198
    implicitHeight: 159

    readonly property string _art: "file://" + Quickshell.shellDir + "/assets/icons/gauges/"

    function _clamp(value) {
        return Math.max(0, Math.min(100, value || 0));
    }

    Image {
        anchors.fill: parent
        source: root._art + "face.png"
        smooth: true
    }

    // cpu.js: left 63, top 34, 10x98, Rotation = percentage * 2.5 - 125.
    // 250 degrees of sweep, starting at lower-left.
    Image {
        x: 63
        y: 34
        width: 10
        height: 98
        source: root._art + "needle-cpu.png"
        smooth: true
        transformOrigin: Item.Center
        rotation: root._clamp(root.cpuValue) * 2.5 - 125

        Behavior on rotation {
            NumberAnimation {
                duration: 600
                easing.type: Easing.OutCubic
            }
        }
    }

    // cpu.js: left 137, top 16, 10x70, Rotation = percentage * 2 - 75.
    // A shorter needle over a 200 degree sweep.
    Image {
        x: 137
        y: 16
        width: 10
        height: 70
        source: root._art + "needle-mem.png"
        smooth: true
        transformOrigin: Item.Center
        rotation: root._clamp(root.memValue) * 2 - 75

        Behavior on rotation {
            NumberAnimation {
                duration: 600
                easing.type: Easing.OutCubic
            }
        }
    }

    // Hub caps first, then the glass — the reflection has to sit above
    // everything or the dials read as flat print rather than as something
    // under a lens.
    Image {
        anchors.fill: parent
        source: root._art + "hub.png"
        smooth: true
    }

    Image {
        anchors.fill: parent
        source: root._art + "glass.png"
        smooth: true
    }

    // The little LCD window printed into each dial face. cpu.js fills these
    // too (cpuBackground 56,108 and memoryBackground 135,63, both 11px) —
    // left empty they read as a dead slot in the artwork.
    Text {
        x: 56
        y: 108
        width: 30
        horizontalAlignment: Text.AlignHCenter
        text: Math.round(root._clamp(root.cpuValue))
        font.pixelSize: 11
        font.bold: true
        color: "#f0a830"
    }

    Text {
        x: 135
        y: 63
        width: 24
        horizontalAlignment: Text.AlignHCenter
        text: Math.round(root._clamp(root.memValue))
        font.pixelSize: 11
        font.bold: true
        color: "#f0a830"
    }

    // Hover zones for the exact percentage, since the printed LCD digits
    // are tiny at this scale. HoverHandler, not MouseArea — see
    // BarButtonBase's header: MouseArea hover is exclusive, so a nested
    // one would steal hover from (and flicker) the bar button containing
    // this widget. Sized from cpu.js's own dial centres (cpu ~68,83;
    // mem ~142,51) against the 198x159 face: a clean vertical split at
    // x=118, with no overlap. Overlapping zones would both report hovered
    // at once — that is precisely what HoverHandler allows, and here it
    // would surface two tooltips over the same pixel.
    Item {
        id: dgCpuZone
        x: 0
        y: 0
        width: 118
        height: 159
        readonly property bool hovered: dgCpuHH.hovered

        HoverHandler {
            id: dgCpuHH
        }

        Tooltip {
            target: dgCpuZone
            anchorTarget: root
            text: Math.round(root._clamp(root.cpuValue)) + "%"
        }
    }

    Item {
        id: dgMemZone
        x: 118
        y: 0
        width: 80
        height: 159
        readonly property bool hovered: dgMemHH.hovered

        HoverHandler {
            id: dgMemHH
        }

        Tooltip {
            target: dgMemZone
            anchorTarget: root
            text: Math.round(root._clamp(root.memValue)) + "%"
        }
    }
}
