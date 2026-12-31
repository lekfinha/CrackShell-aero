import QtQuick
import QtQuick.Shapes

import qs.config

// GlassPane
// ---------
// The Aero glass surface, as one reusable Rectangle: a translucent
// two-tone body with a lit top rim and a shaded bottom one. Drop it in
// wherever a panel used to paint a flat `color` rectangle.
//
// The tint comes from the caller (and so, usually, from the generated
// theme), while the translucency and the highlights stay fixed — the same
// split the bar uses, and the one the original Aero used: one glass
// treatment, recoloured per wallpaper.
//
// IMPORTANT: this paints translucency, not blur. A layer-shell surface
// can't blur its own backdrop, so the frosting comes from Hyprland's
// `blur-quickshell` layer rule (config/rules.lua). Without that rule these
// panes are clear tinted glass, not frosted.
//
// Inner content — list rows, cards, keycaps — should stay opaque against
// this rather than stacking more translucency, which stops being legible
// fast.
//
// Usage:
//   GlassPane {
//       anchors.fill: parent
//       radius: 16
//       tint: Colors.md3.surface_container
//   }
Rectangle {
    id: root

    property color tint: Colors.md3.surface_container
    property real glassOpacity: Aero.panelOpacity

    // Off for a pane whose edges are clipped or butt against something,
    // where a bright line would read as a seam rather than a lit edge.
    property bool rims: true

    readonly property color _upper: Qt.lighter(tint, 1.45)
    readonly property color _lower: Qt.darker(tint, 1.1)

    function _glass(base, scale) {
        return Qt.rgba(base.r, base.g, base.b, root.glassOpacity * (scale ?? 1));
    }

    // Hard split at the halfway mark, the way the bar does it: the
    // two-tone band is what reads as a Vista/7 surface. A smooth fade,
    // which this used to be, reads as a generic gradient and is what made
    // the popups look like grey plastic next to the bar.
    gradient: Gradient {
        GradientStop {
            position: 0.0
            color: root._glass(root._upper)
        }
        GradientStop {
            position: 0.5
            color: root._glass(root._upper, 0.95)
        }
        GradientStop {
            position: 0.5
            color: root._glass(root._lower)
        }
        GradientStop {
            position: 1.0
            color: root._glass(root._lower, 1.05)
        }
    }

    // The gloss band. Without it a translucent pane over dark content just
    // looks dark — this is what makes the surface read as lit glass
    // regardless of what happens to be behind it, and it's the same trick
    // the bar's buttons use. Its hard lower edge is the point; fade it and
    // the pane goes back to looking like a plain gradient.
    property bool gloss: true
    property real glossHeight: 0.4

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 1
        height: (parent.height - 2) * root.glossHeight
        visible: root.gloss

        topLeftRadius: root.radius
        topRightRadius: root.radius
        bottomLeftRadius: 2
        bottomRightRadius: 2

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Qt.rgba(1, 1, 1, 0.16)
            }
            GradientStop {
                position: 1.0
                color: Qt.rgba(1, 1, 1, 0.03)
            }
        }
    }

    // The slanted reflections of a Windows 7 frame, on any pane big enough
    // to have them. One shape filled with one banded gradient, so they stop
    // at the rounded corners without clipping anything.
    property bool streaks: height > 120

    Shape {
        id: reflections
        anchors.fill: parent
        anchors.margins: 1
        visible: root.streaks

        // Across the bands, which lean 28 degrees like Windows' own.
        readonly property real reach: width * 0.883 + height * 0.469

        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x2: reflections.reach * 0.883
                y2: reflections.reach * 0.469

                GradientStop { position: 0.08; color: "#00ffffff" }
                GradientStop { position: 0.0801; color: "#1affffff" }
                GradientStop { position: 0.16; color: "#0affffff" }
                GradientStop { position: 0.1601; color: "#00ffffff" }
                GradientStop { position: 0.22; color: "#00ffffff" }
                GradientStop { position: 0.2201; color: "#16ffffff" }
                GradientStop { position: 0.40; color: "#05ffffff" }
                GradientStop { position: 0.4001; color: "#00ffffff" }
                GradientStop { position: 0.60; color: "#00ffffff" }
                GradientStop { position: 0.6001; color: "#12ffffff" }
                GradientStop { position: 0.64; color: "#0affffff" }
                GradientStop { position: 0.6401; color: "#00ffffff" }
                GradientStop { position: 0.70; color: "#00ffffff" }
                GradientStop { position: 0.7001; color: "#14ffffff" }
                GradientStop { position: 0.92; color: "#04ffffff" }
                GradientStop { position: 0.9201; color: "#00ffffff" }
            }

            PathRectangle {
                width: reflections.width
                height: reflections.height
                radius: Math.max(0, root.radius - 1)
            }
        }
    }

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.radius / 2
        anchors.rightMargin: root.radius / 2
        height: 1
        visible: root.rims
        color: Aero.highlight
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.radius / 2
        anchors.rightMargin: root.radius / 2
        height: 1
        visible: root.rims
        color: Qt.rgba(0, 0, 0, 0.22)
    }
}
