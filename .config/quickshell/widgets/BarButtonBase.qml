import QtQuick

import qs.config
import qs.widgets

// BarButtonBase
// -------------
// Shared hover/press/checked styling and click handling for every bar
// button (ClockButton, WeatherButton, SystemStatsButton, PowerButton...).
// Owns the pill-shaped background and its Material-style "state layer"
// (a translucent overlay that darkens/lightens on hover and press), plus
// left/right click signals. Content — icon, text, whatever — is placed
// inside via the default property, following the same pattern as
// PanelBase.
//
// Tooltip handling is intentionally NOT built in beyond a single
// optional convenience property (tooltipText), because not every bar
// button has exactly one thing to show a tooltip for. A button like
// ClockButton has one icon, so `tooltipText: "3:45 PM"` is enough. A
// button like SystemStatsButton shows several icons (cpu/gpu/ram/
// battery) side by side, each needing its own tooltip — that doesn't fit
// a single string property on the button as a whole. For that case, skip
// tooltipText entirely and nest a Widgets.Tooltip per icon inside the
// button's content instead; both approaches use the same Tooltip visual
// under the hood, so they stay consistent.
//
// Usage (simple, single icon):
//   BarButtonBase {
//       tooltipText: "Clock"
//
//       onClicked: InfoPanel.show(InfoPanel.WeatherTab)
//
//       Widgets.Icon {
//           name: "weather"
//       }
//   }
//
// Usage (composite, multiple icons/tooltips):
//   BarButtonBase {
//       id: button
//
//       Row {
//           spacing: 4
//
//           Item {
//               id: cpuWrap
//               width: cpuIcon.size
//               height: cpuIcon.size
//               readonly property bool hovered: cpuHover.hovered
//
//               Widgets.Icon {
//                   id: cpuIcon
//                   name: "cpu"
//               }
//
//               HoverHandler {
//                   id: cpuHover
//               }
//           }
//
//           // Additional icons...
//       }
//
//       Widgets.Tooltip {
//           target: cpuWrap
//           anchorTarget: button
//           text: cpuUsage + "%"
//       }
//   }
//
// Per-icon hover for the composite case, if an icon needs its own hover
// state (e.g. for its Tooltip): use HoverHandler, not MouseArea. Unlike
// MouseArea.containsMouse, a HoverHandler isn't "blocked" by another
// pointer-handling item sitting visually on top of/near it — multiple
// HoverHandlers can independently report hovered:true at the same time.
// A MouseArea-based approach here will make this button's own hover
// state layer flicker off whenever a nested icon claims the hover, since
// only one MouseArea "owns" hover at a given point. `anchorTarget` is
// then used so the tooltip remains vertically aligned with the button
// itself while still being horizontally centered on the hovered icon.

Item {
    id: root

    // --- content -------------------------------------------------------
    // .data (not .children!) so this accepts both visual Items and
    // non-Item children — specifically Widgets.Tooltip, which is now a
    // PopupWindow, not an Item. As a side benefit, anything landing in
    // .data-but-not-.children (like a Tooltip) is invisible to
    // childrenRect below, so it can't distort this button's auto-sizing.
    default property alias contentChildren: contentRow.data
    readonly property alias contentItem: contentRow

    // --- sizing / appearance ------------------------------------------------------
    property real horizontalPadding: 10
    property real verticalPadding: 6
    property real radius: height / 2

    property color idleColor: Colors.md3.surface
    property color stateLayerColor: checked ? Colors.md3.primary : Colors.md3.on_surface
    property real hoverOpacity: 0.08
    property real pressOpacity: 0.14
    property color checkedBackgroundColor: Colors.md3.primary_container

    // --- state ------------------------------------------------------
    // hovered comes from a dedicated HoverHandler, not
    // mouseArea.containsMouse — MouseArea-based hover is exclusive, so
    // the moment a nested per-icon hover area (composite buttons) claims
    // the hover, this button's own mouseArea.containsMouse would flip
    // false and the state layer below would flicker off. HoverHandler
    // doesn't have that problem: it isn't blocked by another
    // pointer-handling item on top of it, so it stays accurate across
    // the whole button regardless of what's nested inside.
    readonly property bool hovered: hoverHandler.hovered
    readonly property bool pressed: mouseArea.pressed
    // For buttons that toggle something open (ControlPanelButton,
    // NotificationsButton...) rather than just firing an action.
    property bool checked: false

    // --- optional single tooltip, see file header for when NOT to use this ------------------------------------------------------
    property string tooltipText: ""

    signal clicked
    signal rightClicked

    // Sizing reads the content's own implicit size directly, rather than
    // going through contentRow.childrenRect — childrenRect turned out not
    // to reliably reflect a Row-wrapped composite child's real size (the
    // single-icon case worked because Icon has its own implicitWidth; a
    // Row wrapping several icons didn't propagate through childrenRect
    // the same way). Icon sets implicitWidth explicitly, and Row computes
    // its own implicitWidth natively as a positioner, so reading straight
    // off whatever's actually in contentRow sidesteps the issue entirely.
    readonly property Item primaryContent: contentRow.children.length > 0 ? contentRow.children[0] : null

    // Square by default (most bar buttons are icon-only) but grows to fit
    // wider content like a clock's text label. Height defaults to the
    // bar's own height so every button lines up regardless of content.
    implicitWidth: Math.max(implicitHeight, (primaryContent ? primaryContent.implicitWidth : 0) + horizontalPadding * 2)
    implicitHeight: Settings.bar.height - 4

    // --- Aero gel ------------------------------------------------------
    //
    // Three stacked layers, which is how the original buttons were built:
    // a translucent tinted body, a bright gloss over its top half with a
    // hard lower edge, and rims that fake a lit top and a shaded bottom.
    // The tint still comes from the theme, so these re-colour with the
    // wallpaper exactly like the bar behind them.
    //
    // Slightly less transparent than the bar itself (glassAlpha below) so a
    // button reads as something sitting ON the glass rather than a hole in
    // it — the bar is already showing blurred wallpaper through it, and two
    // fully translucent layers stacked stop being legible.
    readonly property color glassTint: checked ? checkedBackgroundColor : idleColor
    readonly property real glassAlpha: checked ? 0.8 : 0.42

    function glass(base, scale) {
        return Qt.rgba(base.r, base.g, base.b, root.glassAlpha * (scale ?? 1));
    }

    Rectangle {
        id: body

        anchors.fill: parent
        radius: root.radius

        readonly property color upper: Qt.lighter(root.glassTint, 1.3)
        readonly property color lower: Qt.darker(root.glassTint, 1.12)

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.glass(body.upper)
            }
            GradientStop {
                position: 1.0
                color: root.glass(body.lower)
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        // The gloss. Its hard bottom edge is the whole trick — fade it out
        // smoothly instead and the button looks like a soft gradient blob
        // rather than something with a lit surface.
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: (parent.height - 2) * 0.5

            topLeftRadius: root.radius
            topRightRadius: root.radius
            bottomLeftRadius: 2
            bottomRightRadius: 2

            opacity: root.hovered ? 1 : 0.82

            Behavior on opacity {
                NumberAnimation {
                    duration: 100
                }
            }

            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Qt.rgba(1, 1, 1, 0.3)
                }
                GradientStop {
                    position: 1.0
                    color: Qt.rgba(1, 1, 1, 0.05)
                }
            }
        }

        // Lit top rim and shaded bottom rim. Inset by the radius so they
        // stop before the pill's curve instead of cutting across it.
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: root.radius / 2
            anchors.rightMargin: root.radius / 2
            height: 1
            color: Qt.rgba(1, 1, 1, 0.42)
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: root.radius / 2
            anchors.rightMargin: root.radius / 2
            height: 1
            color: Qt.rgba(0, 0, 0, 0.2)
        }
    }

    // Material-style state layer: a translucent overlay whose opacity
    // steps up on hover and again on press, independent of the checked
    // background beneath it.
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.stateLayerColor
        opacity: root.pressed ? root.pressOpacity : (root.hovered ? root.hoverOpacity : 0)

        Behavior on opacity {
            NumberAnimation {
                duration: 100
            }
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.rightClicked();
            else
                root.clicked();
        }
    }

    // Declared AFTER mouseArea purely so content renders visually on top
    // of the background/state-layer rectangles beneath it — no longer a
    // hover-priority workaround now that hovered comes from HoverHandler
    // above, which isn't affected by stacking order.
    Item {
        id: contentRow
        anchors.centerIn: parent
        implicitWidth: root.primaryContent ? root.primaryContent.implicitWidth : 0
        implicitHeight: root.primaryContent ? root.primaryContent.implicitHeight : 0
    }

    Tooltip {
        target: root
        text: root.tooltipText
    }
}
