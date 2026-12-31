import QtQuick
import Quickshell

import qs.config
import qs.widgets

// Same PopupWindow + anchor.item mechanics as Tooltip.qml, but a generic
// content container instead of a fixed `text` property — for hover popups
// richer than a one-line label (e.g. the workspace window-list preview).
//
// Like Tooltip: target must expose a `hovered` bool. Position is computed
// once, right before the popup becomes visible — it does not live-track
// the target moving while already open.
PopupWindow {
    id: root

    // Not required: the container assigns this once something is actually
    // hovered, rather than at instantiation time.
    property Item target: null
    property int padding: 8

    // Driven by the caller (e.g. a debounce timer), not target.hovered
    // directly — this widget doesn't own the show/hide timing, only the
    // rendering and positioning once told to show.
    property bool open: false

    // Whether the pointer is on the popup itself, for a caller that lets it
    // be reached.
    readonly property alias hovered: hover.hovered

    default property alias content: contentContainer.data

    color: "transparent"

    anchor.item: target
    anchor.rect.x: target ? (target.width - implicitWidth) / 2 : 0
    anchor.rect.y: !target ? 0 : Settings.barAtBottom ? -implicitHeight - 4 : target.height + 4

    implicitWidth: contentContainer.childrenRect.width + padding * 2
    implicitHeight: contentContainer.childrenRect.height + padding * 2

    visible: open && target !== null

    GlassPane {
        anchors.fill: parent
        radius: 8
        tint: Colors.md3.surface_container
        glassOpacity: Aero.cardOpacity
        border.color: Colors.md3.outline_variant
        border.width: 1
    }

    HoverHandler {
        id: hover
    }

    Item {
        id: contentContainer
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
