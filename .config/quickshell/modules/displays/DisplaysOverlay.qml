import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services
import qs.widgets

// DisplaysOverlay
// ---------------
// Visual multi-monitor manager, KDE/Windows style: a to-scale map of the
// current layout on top, Win+P-style whole-layout presets under it, and
// per-monitor controls for whichever monitor is selected.
//
// Same shape as ShortcutsWindow/WorkspaceOverlay (full-screen scrim +
// card, toggled via IpcHandler since a layer-shell client can't grab a
// global hotkey on its own), but a centered fixed-size card rather than a
// screen-filling one — this is a dialog, not a cheat sheet.
//
// All the actual monitor reading/writing lives in services/Displays.qml;
// this file is only the UI. Topology is refetched on open, since nothing
// here listens for hotplug while hidden.
PanelWindow {
    id: root

    visible: false
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    exclusiveZone: 0

    // `screen` is deliberately NOT a binding: assigning it null (which a
    // find() over Quickshell.screens does whenever focusedName hasn't
    // resolved yet) segfaults inside QWindow::setScreen. open() assigns it
    // imperatively instead, and only ever to a screen that actually exists.

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // Which monitor the detail section below the map is editing.
    property string selectedName: ""

    readonly property var selected: Displays.monitorByName(root.selectedName)

    function toggle() {
        if (visible)
            close();
        else
            open();
    }

    function open() {
        Displays.refresh();

        // Show up on the monitor being used rather than whichever output the
        // compositor picks by default — resolved here, before the window is
        // mapped, and skipped entirely if it doesn't resolve to a real screen.
        const target = Quickshell.screens.find(s => s.name === Displays.focusedName);
        if (target)
            root.screen = target;

        // Start on the monitor the pointer/focus is already on, same
        // "open where you already are" default WorkspaceOverlay uses.
        if (!root.selectedName || !Displays.monitorByName(root.selectedName))
            root.selectedName = Displays.focusedName;

        visible = true;
    }

    function close() {
        visible = false;
    }

    IpcHandler {
        target: "displays"

        function toggle(): void {
            root.toggle();
        }

        function close(): void {
            root.close();
        }

        // The same two the confirmation bar offers. Exposed so a layout can
        // be confirmed or undone from a script or a keybind, which is the
        // only route left if the change put the panel on a screen you can
        // no longer see.
        function keep(): void {
            Displays.keepLayout();
        }

        function revert(): void {
            Displays.revertLayout();
        }

        // Per-screen bar visibility, exposed here rather than in a handler
        // of its own so a keybind can hit it without opening the GUI.
        function toggleBar(): void {
            Displays.toggleBarOnFocused();
        }

        // The same presets the GUI's "Disposición" row offers, callable
        // without opening it — `only` in particular is the whole point of a
        // Win+P style shortcut ("just the external one, now").
        function only(name: string): void {
            Displays.refresh(() => Displays.useOnly(name));
        }

        function extend(): void {
            Displays.refresh(() => Displays.extend());
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        onActivated: root.close()
    }

    // ---- shared small controls -------------------------------------------

    component Pill: Gloss {
        id: pill

        required property string label
        property bool active: false
        signal clicked

        implicitWidth: pillLabel.implicitWidth + 28
        implicitHeight: 30
        radius: 15

        color: pill.active ? Colors.md3.primary : (pillMouse.containsMouse ? Colors.md3.surface_container_highest : "transparent")
        border.color: pill.active ? Colors.md3.primary : Colors.md3.outline_variant
        border.width: 1

        Text {
            id: pillLabel
            anchors.centerIn: parent
            text: pill.label
            font.pixelSize: 12
            color: pill.active ? Colors.md3.on_primary : Colors.md3.on_surface
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    component DetailRow: Item {
        id: detailRow

        required property string label
        default property alias content: contentHolder.data

        width: parent.width
        implicitHeight: Math.max(28, contentHolder.childrenRect.height)

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 110
            text: detailRow.label
            font.pixelSize: 13
            color: Colors.md3.on_surface_variant
        }

        Item {
            id: contentHolder
            anchors.left: parent.left
            anchors.leftMargin: 120
            anchors.right: parent.right
            anchors.top: parent.top
            implicitHeight: childrenRect.height
            height: childrenRect.height
        }
    }

    // ---- scrim ------------------------------------------------------------

    Rectangle {
        anchors.fill: parent
        color: Colors.md3.scrim
        opacity: 0.5

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    // ---- card ---------------------------------------------------------

    GlassPane {
        id: card

        anchors.centerIn: parent
        width: 760
        // Follows its content rather than a fixed height, so expanding the
        // resolution dropdown grows the dialog instead of overflowing it.
        height: header.height + body.implicitHeight + 52
        radius: 16
        tint: Colors.md3.surface_container

        // Swallow clicks so they don't fall through to the scrim and close.
        MouseArea {
            anchors.fill: parent
        }

        Item {
            id: header

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 20
            height: closeButton.height

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                text: Strings.tr("disp.title")
                font.pixelSize: 20
                font.bold: true
                color: Colors.md3.on_surface
            }

            // A display change can leave the screen unusable, and an
            // unusable screen is the one state you can't click your way out
            // of — so every change reverts on its own unless it's kept.
            // Nothing is written to the saved layout until Keep is pressed.
            Row {
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                visible: Displays.awaitingConfirm

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Strings.tr("disp.confirm").replace("%1", Displays.confirmLeft)
                    color: Colors.md3.on_surface
                    font.pixelSize: 13
                }

                Pill {
                    anchors.verticalCenter: parent.verticalCenter
                    label: Strings.tr("disp.keep")
                    onClicked: Displays.keepLayout()
                }

                Pill {
                    anchors.verticalCenter: parent.verticalCenter
                    label: Strings.tr("disp.revert")
                    onClicked: Displays.revertLayout()
                }
            }

            PanelCloseButton {
                id: closeButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                onClicked: root.close()
            }
        }

        Column {
            id: body

            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 20
            anchors.topMargin: 12
            spacing: 14

            // ---- to-scale map of the active layout --------------------

            Gloss {
                id: mapArea

                width: parent.width
                height: 190
                radius: 12
                color: Colors.md3.surface_container_high

                // Bounding box over the enabled monitors, in Hyprland's
                // logical coordinate space (physical mode / scale) — that's
                // the space its x/y are already expressed in.
                readonly property var box: {
                    let minX = Infinity;
                    let minY = Infinity;
                    let maxX = -Infinity;
                    let maxY = -Infinity;

                    for (const m of Displays.enabledMonitors) {
                        const logicalWidth = m.width / m.scale;
                        const logicalHeight = m.height / m.scale;
                        minX = Math.min(minX, m.x);
                        minY = Math.min(minY, m.y);
                        maxX = Math.max(maxX, m.x + logicalWidth);
                        maxY = Math.max(maxY, m.y + logicalHeight);
                    }

                    if (!isFinite(minX))
                        return {
                            x: 0,
                            y: 0,
                            width: 1,
                            height: 1
                        };

                    return {
                        x: minX,
                        y: minY,
                        width: Math.max(1, maxX - minX),
                        height: Math.max(1, maxY - minY)
                    };
                }

                // Scale factor that fits the whole arrangement inside the
                // map with a bit of breathing room on the tighter axis.
                readonly property real fit: Math.min(width * 0.88 / box.width, height * 0.8 / box.height)

                // Pixel position of the layout's top-left corner within the
                // map — the other half of the logical <-> pixel conversion
                // the tiles and their dragging both need.
                readonly property real originX: width / 2 - box.width * fit / 2
                readonly property real originY: height / 2 - box.height * fit / 2

                Text {
                    anchors.centerIn: parent
                    visible: Displays.enabledMonitors.length === 0
                    text: Strings.tr("disp.none")
                    color: Colors.md3.on_surface_variant
                    font.pixelSize: 13
                }

                Repeater {
                    model: Displays.enabledMonitors

                    delegate: Gloss {
                        id: tile

                        required property var modelData

                        readonly property real logicalWidth: modelData.width / modelData.scale
                        readonly property real logicalHeight: modelData.height / modelData.scale
                        readonly property bool isSelected: modelData.name === root.selectedName

                        // Dragging writes x/y directly, which replaces these
                        // bindings with plain values — so they're installed as
                        // explicit bindings that can be put back on drop.
                        function bindToLayout() {
                            x = Qt.binding(() => mapArea.originX + (tile.modelData.x - mapArea.box.x) * mapArea.fit);
                            y = Qt.binding(() => mapArea.originY + (tile.modelData.y - mapArea.box.y) * mapArea.fit);
                        }

                        Component.onCompleted: tile.bindToLayout()

                        width: logicalWidth * mapArea.fit
                        height: logicalHeight * mapArea.fit

                        radius: 6
                        color: isSelected ? Colors.md3.primary_container : Colors.md3.surface_container_lowest
                        border.color: isSelected ? Colors.md3.primary : Colors.md3.outline_variant
                        border.width: isSelected ? 2 : 1

                        Column {
                            anchors.centerIn: parent
                            spacing: 2

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData.name
                                font.pixelSize: 13
                                font.bold: true
                                color: Colors.md3.on_surface
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData.width + "x" + tile.modelData.height
                                font.pixelSize: 11
                                color: Colors.md3.on_surface_variant
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: Displays.barHiddenOn(tile.modelData.name)
                                text: Strings.tr("displays.noBar")
                                font.pixelSize: 10
                                color: Colors.md3.on_surface_variant
                            }
                        }

                        // TapHandler + DragHandler rather than a MouseArea:
                        // pointer handlers negotiate with each other, so a
                        // click still selects while a press-and-move drags.
                        TapHandler {
                            onTapped: root.selectedName = tile.modelData.name
                        }

                        HoverHandler {
                            cursorShape: Qt.OpenHandCursor
                        }

                        DragHandler {
                            id: tileDrag
                            target: tile

                            onActiveChanged: {
                                if (active) {
                                    root.selectedName = tile.modelData.name;
                                    return;
                                }

                                // Pixels back to Hyprland's logical space, then
                                // snapped so the screen ends up touching its
                                // neighbour instead of floating near it.
                                const droppedX = mapArea.box.x + (tile.x - mapArea.originX) / mapArea.fit;
                                const droppedY = mapArea.box.y + (tile.y - mapArea.originY) / mapArea.fit;
                                const snapped = Displays.snapPosition(tile.modelData.name, droppedX, droppedY);

                                Displays.setPosition(tile.modelData.name, snapped.x, snapped.y);

                                // Back under the layout's control — the tile
                                // settles onto whatever Hyprland reports once
                                // the change lands, not where it was dropped.
                                tile.bindToLayout();
                            }
                        }
                    }
                }
            }

            // ---- disabled outputs ---------------------------------------
            // Rendered as a plain strip rather than placed on the map: a
            // disabled output's reported x/y/width/height is whatever was
            // last set on it, so positioning it to scale would draw a
            // ghost rectangle at a meaningless spot.

            Row {
                width: parent.width
                height: visible ? 30 : 0
                visible: Displays.disabledMonitors.length > 0
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Strings.tr("disp.off")
                    font.pixelSize: 12
                    color: Colors.md3.on_surface_variant
                }

                Repeater {
                    model: Displays.disabledMonitors

                    delegate: Pill {
                        required property var modelData

                        anchors.verticalCenter: parent.verticalCenter
                        label: modelData.name
                        active: modelData.name === root.selectedName
                        onClicked: root.selectedName = modelData.name
                    }
                }
            }

            // ---- whole-layout presets (Win+P style) ---------------------

            Column {
                width: parent.width
                spacing: 6

                Text {
                    text: Strings.tr("disp.layout")
                    font.pixelSize: 13
                    font.bold: true
                    color: Colors.md3.on_surface
                }

                Flow {
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: Displays.monitors

                        delegate: Pill {
                            required property var modelData

                            label: "Solo " + modelData.name
                            onClicked: Displays.useOnly(modelData.name)
                        }
                    }

                    Pill {
                        label: Strings.tr("disp.extend")
                        onClicked: Displays.extend()
                    }

                    Pill {
                        label: Strings.tr("disp.mirror")
                        enabled: Displays.monitors.length > 1
                        opacity: enabled ? 1 : 0.4
                        // Mirrors every other output onto the selected one,
                        // so "duplicate" follows whatever is selected rather
                        // than assuming the laptop panel is the source.
                        onClicked: if (root.selectedName)
                            Displays.mirrorTo(root.selectedName)
                    }
                }
            }

            // ---- per-monitor detail -------------------------------------

            Gloss {
                width: parent.width
                // Minimum keeps the empty-state message from overflowing a
                // box collapsed to its (invisible) content.
                height: Math.max(120, detailColumn.implicitHeight + 32)
                radius: 12
                color: Colors.md3.surface_container_high

                Text {
                    anchors.centerIn: parent
                    visible: !root.selected
                    text: Strings.tr("disp.pick")
                    color: Colors.md3.on_surface_variant
                    font.pixelSize: 13
                }

                Column {
                    id: detailColumn

                    // Anchored on three sides, not filled — height has to come
                    // FROM the content here, since the box above sizes itself
                    // from this column's implicitHeight.
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 16
                    spacing: 10
                    visible: !!root.selected

                    Text {
                        width: parent.width
                        text: (root.selected?.name ?? "") + "  —  " + (root.selected?.description ?? "")
                        font.pixelSize: 13
                        font.bold: true
                        color: Colors.md3.on_surface
                        elide: Text.ElideRight
                    }

                    DetailRow {
                        label: Strings.tr("disp.state")

                        Row {
                            spacing: 8

                            Pill {
                                label: Strings.tr("disp.on")
                                active: !(root.selected?.disabled ?? false)
                                onClicked: Displays.setEnabled(root.selectedName, true)
                            }

                            Pill {
                                label: Strings.tr("disp.offOne")
                                active: root.selected?.disabled ?? false
                                // Refuse to turn off the last one standing —
                                // a session with zero outputs is unrecoverable
                                // without a TTY.
                                enabled: Displays.enabledMonitors.length > 1
                                opacity: enabled ? 1 : 0.4
                                onClicked: Displays.setEnabled(root.selectedName, false)
                            }
                        }
                    }

                    DetailRow {
                        label: Strings.tr("disp.bar")

                        Pill {
                            label: Displays.barHiddenOn(root.selectedName) ? Strings.tr("displays.barHidden") : Strings.tr("displays.barShown")
                            active: !Displays.barHiddenOn(root.selectedName)
                            onClicked: Displays.toggleBar(root.selectedName)
                        }
                    }

                    DetailRow {
                        label: Strings.tr("disp.resolution")

                        Dropdown {
                            width: 220
                            options: Displays.modesFor(root.selected)
                            value: Displays.currentModeValue(root.selected)
                            onSelected: newValue => Displays.setMode(root.selectedName, newValue)
                        }
                    }

                    DetailRow {
                        label: Strings.tr("disp.scale")

                        Dropdown {
                            width: 220
                            options: Displays.scaleOptions
                            value: root.selected?.scale ?? 1
                            onSelected: newValue => Displays.setScale(root.selectedName, newValue)
                        }
                    }

                    DetailRow {
                        label: Strings.tr("disp.position")

                        Row {
                            spacing: 8

                            // Placement is relative to the other screens
                            // rather than absolute coordinates — with two
                            // monitors "which side is it on" IS the whole
                            // question, and it needs no drag handling.
                            Repeater {
                                model: [
                                    {
                                        side: "left",
                                        label: Strings.tr("disp.left")
                                    },
                                    {
                                        side: "right",
                                        label: Strings.tr("disp.right")
                                    },
                                    {
                                        side: "up",
                                        label: Strings.tr("disp.up")
                                    },
                                    {
                                        side: "down",
                                        label: Strings.tr("disp.down")
                                    }
                                ]

                                delegate: Pill {
                                    required property var modelData

                                    label: modelData.label
                                    // Nothing to be relative TO if this is the
                                    // only screen that's on.
                                    enabled: Displays.enabledMonitors.length > 1 && !(root.selected?.disabled ?? false)
                                    opacity: enabled ? 1 : 0.4
                                    onClicked: Displays.placeRelative(root.selectedName, modelData.side)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
