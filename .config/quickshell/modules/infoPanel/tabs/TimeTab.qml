import QtQuick

import qs.config
import qs.services
import qs.widgets
import "time"
import "time/freeplace.js" as Free

// Time tab layout: a board of modules that can be dragged anywhere in two
// dimensions — side by side, or stacked one on top of another.
//
// The arrangement is a list of columns, each a list of module ids:
//
//     [["calendar"], ["analog", "digital"], ["datecard", "countdown"]]
//
// which is the default: the month grid full height down one side, the two
// clocks stacked beside it, the two paper sheets stacked beside those.
// Columns rather than grid coordinates because a column already says
// everything a coordinate pair would — order across, order down, and how
// tall each cell is — without anybody having to keep spans consistent. A
// column holding one module is simply full height.
//
// Dropping follows one rule: land on the middle of a column and the module
// joins it, stacking; land near the seam between two columns, or past
// either end, and it becomes a column of its own. That's what lets the
// board go from three columns to five and back.
//
// How the drag works, since the obvious shape of it doesn't:
//
//   The Repeater's model is `modules`, which never changes. The arrangement
//   lives in a separate `layout`, and a tile's geometry is looked up from
//   it. Reordering therefore only moves tiles; it never touches the model.
//   Had the model itself been reordered, Repeater would destroy and rebuild
//   every delegate mid-gesture — including the one under the cursor, which
//   ends the drag.
//
//   Each tile uses a DragHandler rather than a MouseArea so it can coexist
//   with the MouseAreas inside the modules (clicking one cycles its skin). A
//   handler only takes the exclusive grab once the drag threshold is passed,
//   so a tap still reaches the widget underneath and a drag still wins.
//
// With `timeTab.free` on, none of that: a module stays where it's dropped, over
// another if need be, at the size its corner is dragged to. The columns are
// still where a module nobody has moved sits.
Item {
    id: root

    anchors.fill: parent

    readonly property int spacing: 8
    readonly property var modules: ["calendar", "analog", "digital", "datecard", "countdown"].concat(root.extras)
    // Off until asked for, unlike the rest.
    readonly property var extras: ["note", "note2", "note3", "photo"]

    // Relative widths. The grid has a floor — seven day columns plus the
    // week numbers stop shrinking at some point and start overflowing — so
    // its weight is set to the share of the row it's known to fit in.
    readonly property var weights: ({
            calendar: 1.35,
            analog: 0.62,
            digital: 0.62,
            datecard: 0.52,
            countdown: 0.52,
            note: 0.62,
            note2: 0.62,
            note3: 0.62,
            photo: 0.8
        })

    // Reassigned while dragging, which drops the binding — intended, since
    // from then on the drag owns it.
    property var layout: root.sanitized(Settings.timeTab.layout)

    readonly property var hidden: {
        const off = root.asList(Settings.timeTab.hiddenModules) ?? [], on = root.asList(Settings.timeTab.extras) ?? [];
        return root.modules.filter(id => root.extras.indexOf(id) >= 0 ? on.indexOf(id) < 0 : off.indexOf(id) >= 0);
    }

    // What's actually drawn: hidden modules removed, and any column they
    // emptied removed with them so it doesn't hold open a gap.
    readonly property var columns: root.layout.map(col => col.filter(id => root.hidden.indexOf(id) < 0)).filter(col => col.length > 0)

    readonly property bool free: Settings.timeTab.free
    readonly property var savedPlaces: Free.parse(Settings.timeTab.places, root.modules)

    // Bottom to top, visible modules only.
    readonly property var places: {
        if (!root.free || root.width <= 0 || root.height <= 0)
            return [];
        const moved = root.savedPlaces.filter(p => root.hidden.indexOf(p[0]) < 0);
        const widths = root.columnWidths(root.columns);
        const still = [];
        root.columns.forEach((col, c) => col.forEach((id, r) => {
                    const h = root.cellHeight(col.length);
                    if (!moved.some(p => p[0] === id))
                        still.push([id, root.columnX(root.columns, c) / root.width, r * (h + root.spacing) / root.height, widths[c] / root.width, h / root.height]);
                }));
        return still.concat(moved).map(p => Free.fit(p, root.minSize(p[0])));
    }

    // The month needs its seven columns; the rest are art that scales.
    function minSize(id) {
        const px = id === "calendar" ? [300, 230] : [90, 90];
        return [px[0] / root.width, px[1] / root.height];
    }

    // Saves everyone's place, not just this one's: otherwise the modules nobody
    // has moved yet would shuffle when another is hidden.
    function place(id, x, y, w, h) {
        const away = root.savedPlaces.filter(p => root.hidden.indexOf(p[0]) >= 0);
        const p = Free.fit([id, x / root.width, y / root.height, w / root.width, h / root.height], root.minSize(id));
        Settings.timeTab.places = away.concat(Free.put(root.places, p));
    }

    // config.json is hand-editable and the module list changes between
    // versions, so this is forgiving on purpose: unknown names go, repeats
    // go, empty columns go, and any module nobody mentioned is appended as
    // its own column. None of a typo, a stale key or a duplicate should be
    // able to empty the board or put two tiles on one module — two tiles
    // sharing an id resolve to the same cell and stack on each other.
    // JsonAdapter hands back list-likes that are NOT JS Arrays, so
    // Array.isArray says no to every column it loads and the whole saved
    // board gets thrown away. Copying by index is what actually works for
    // both those and the real arrays a drag assigns.
    function asList(value) {
        if (value === null || value === undefined || typeof value === "string" || typeof value.length !== "number")
            return null;
        const out = [];
        for (let i = 0; i < value.length; i++)
            out.push(value[i]);
        return out;
    }

    function sanitized(saved) {
        const seen = [];
        const cols = [];
        for (const raw of root.asList(saved) ?? []) {
            const col = root.asList(raw);
            if (col === null)
                continue;
            const kept = col.filter(id => root.modules.indexOf(id) >= 0 && seen.indexOf(id) < 0);
            for (const id of kept)
                seen.push(id);
            if (kept.length > 0)
                cols.push(kept);
        }
        for (const id of root.modules)
            if (seen.indexOf(id) < 0)
                cols.push([id]);
        return cols;
    }

    // A column is as wide as its widest member wants to be.
    function columnWeight(col) {
        return col.reduce((w, id) => Math.max(w, root.weights[id]), 0);
    }

    function columnWidths(cols) {
        const total = cols.reduce((t, col) => t + root.columnWeight(col), 0);
        const usable = root.width - root.spacing * Math.max(0, cols.length - 1);
        return cols.map(col => total > 0 ? usable * root.columnWeight(col) / total : 0);
    }

    function columnX(cols, index) {
        const widths = root.columnWidths(cols);
        let x = 0;
        for (let i = 0; i < index; i++)
            x += widths[i] + root.spacing;
        return x;
    }

    function cellHeight(rows) {
        return (root.height - root.spacing * Math.max(0, rows - 1)) / Math.max(1, rows);
    }

    function locate(cols, id) {
        for (let c = 0; c < cols.length; c++) {
            const r = cols[c].indexOf(id);
            if (r >= 0)
                return {
                    col: c,
                    row: r
                };
        }
        return null;
    }

    function withoutDragged(dragged) {
        return root.columns.map(col => col.filter(id => id !== dragged)).filter(col => col.length > 0);
    }

    // Resolves a dragged tile's centre to where it would land. `insert` means
    // a new column at that index rather than joining the one there.
    //
    // The seam band is a fraction of each column rather than the literal gap
    // between them: the gap is 8px and nobody can hit it, while a quarter of
    // a column at each edge is an easy target and still leaves a wide middle
    // that reads as "drop onto this one".
    readonly property real seamFraction: 0.25

    function dropTarget(dragged, centerX, centerY) {
        const cols = root.withoutDragged(dragged);
        const widths = root.columnWidths(cols);

        let x = 0;
        for (let c = 0; c < cols.length; c++) {
            const w = widths[c];
            const band = w * root.seamFraction;

            if (centerX < x + band)
                return {
                    col: c,
                    insert: true
                };
            if (centerX < x + w - band) {
                // Inside this column: the row is whichever slot the pointer
                // is nearest, counting the one it would add.
                const rows = cols[c].length + 1;
                const step = root.height / rows;
                return {
                    col: c,
                    row: Math.max(0, Math.min(cols[c].length, Math.floor(centerY / step))),
                    insert: false
                };
            }
            x += w + root.spacing;
        }

        return {
            col: cols.length,
            insert: true
        };
    }

    function applyDrop(dragged, target) {
        const cols = root.withoutDragged(dragged);
        if (target.insert)
            cols.splice(target.col, 0, [dragged]);
        else
            cols[target.col].splice(target.row, 0, dragged);

        if (JSON.stringify(cols) !== JSON.stringify(root.columns))
            root.layout = cols;
    }

    // Floats over the modules rather than taking a slot of its own: it's a
    // control for the tab, not a module in it. Low opacity until hovered so
    // it doesn't compete with the art underneath.
    Gloss {
        id: settingsButton

        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 6
        z: 10

        width: 24
        height: 24
        radius: 12
        color: settingsHover.hovered ? Colors.md3.surface_container_high : "transparent"
        opacity: settingsHover.hovered ? 1 : 0.45

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        Icon {
            anchors.centerIn: parent
            name: "common/settings"
            size: 15
            color: Colors.md3.on_surface_variant
        }

        HoverHandler {
            id: settingsHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: settings.open()
        }
    }

    TimeSettings {
        id: settings

        parent: root
        width: Math.min(300, root.width - 32)
        height: Math.min(implicitHeight, root.height - 32)
        x: (root.width - width) / 2
        y: (root.height - height) / 2
    }

    Repeater {
        model: root.modules

        Item {
            id: tile

            required property string modelData

            readonly property var place: root.locate(root.columns, tile.modelData)
            readonly property bool onDisplay: tile.place !== null

            readonly property int depth: root.places.findIndex(p => p[0] === tile.modelData)
            readonly property var spot: root.places[tile.depth] ?? null

            readonly property real slotX: tile.spot ? tile.spot[1] * root.width : tile.onDisplay ? root.columnX(root.columns, tile.place.col) : 0
            readonly property real slotWidth: tile.spot ? tile.spot[3] * root.width : tile.onDisplay ? root.columnWidths(root.columns)[tile.place.col] : 0
            readonly property real slotHeight: tile.spot ? tile.spot[4] * root.height : tile.onDisplay ? root.cellHeight(root.columns[tile.place.col].length) : 0
            readonly property real slotY: tile.spot ? tile.spot[2] * root.height : tile.onDisplay ? tile.place.row * (tile.slotHeight + root.spacing) : 0

            // Captured when the gesture starts, because the slot moves out
            // from under the tile as the others shuffle around it.
            property real grabbedX: 0
            property real grabbedY: 0

            visible: tile.onDisplay
            width: resize.active ? Math.max(root.minSize(tile.modelData)[0] * root.width, Math.min(root.width - tile.x, tile.slotWidth + resize.activeTranslation.x)) : tile.slotWidth
            height: resize.active ? Math.max(root.minSize(tile.modelData)[1] * root.height, Math.min(root.height - tile.y, tile.slotHeight + resize.activeTranslation.y)) : tile.slotHeight
            x: handler.active ? tile.grabbedX + handler.activeTranslation.x : tile.slotX
            y: handler.active ? tile.grabbedY + handler.activeTranslation.y : tile.slotY
            z: handler.active || resize.active ? root.modules.length : tile.depth

            // A module that outgrows its slot should lose its own edges, not
            // paint over its neighbour.
            clip: true

            Behavior on x {
                enabled: !handler.active
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on y {
                enabled: !handler.active
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            function reposition() {
                if (handler.active && !root.free)
                    root.applyDrop(tile.modelData, root.dropTarget(tile.modelData, tile.x + tile.width / 2, tile.y + tile.height / 2));
            }

            onXChanged: tile.reposition()
            onYChanged: tile.reposition()

            DragHandler {
                id: handler

                // Nothing to move: x and y are bindings above, and handing
                // this a target would fight them.
                target: null
                enabled: !gripHover.hovered && !resize.active && !(body.item?.holdsPointer ?? false)
                cursorShape: Qt.ClosedHandCursor

                // The translation is back to zero by the time it's let go.
                property real lastX: 0
                property real lastY: 0
                onActiveTranslationChanged: if (handler.active) {
                    handler.lastX = handler.activeTranslation.x;
                    handler.lastY = handler.activeTranslation.y;
                }

                onActiveChanged: {
                    if (handler.active) {
                        tile.grabbedX = tile.slotX;
                        tile.grabbedY = tile.slotY;
                    } else if (root.free) {
                        root.place(tile.modelData, tile.grabbedX + handler.lastX, tile.grabbedY + handler.lastY, tile.slotWidth, tile.slotHeight);
                    } else {
                        Settings.timeTab.layout = root.layout;
                    }
                }
            }

            Loader {
                id: body

                anchors.fill: parent
                active: tile.onDisplay
                sourceComponent: {
                    if (tile.modelData === "calendar")
                        return calendarModule;
                    if (tile.modelData === "analog")
                        return analogModule;
                    if (tile.modelData === "digital")
                        return digitalModule;
                    if (tile.modelData === "datecard")
                        return datecardModule;
                    if (tile.modelData === "photo")
                        return photoModule;
                    if (tile.modelData === "note")
                        return noteModule;
                    if (tile.modelData === "note2")
                        return note2Module;
                    if (tile.modelData === "note3")
                        return note3Module;
                    return countdownModule;
                }
            }

            HoverHandler {
                id: tileHover
            }

            // The corner that resizes it, on the free board.
            Item {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: 20
                height: 20
                visible: root.free
                opacity: tileHover.hovered || resize.active ? 1 : 0

                Repeater {
                    model: 6

                    Rectangle {
                        required property int index
                        readonly property int line: index < 3 ? 0 : index < 5 ? 1 : 2

                        x: 14 - 4 * (index - [0, 3, 5][line])
                        y: 14 - 4 * line
                        width: 2
                        height: 2
                        color: Colors.md3.on_surface
                    }
                }

                HoverHandler {
                    id: gripHover
                    cursorShape: Qt.SizeFDiagCursor
                }

                DragHandler {
                    id: resize

                    target: null
                    cursorShape: Qt.SizeFDiagCursor
                    onActiveChanged: if (!active)
                        root.place(tile.modelData, tile.slotX, tile.slotY, tile.slotWidth + lastX, tile.slotHeight + lastY)

                    property real lastX: 0
                    property real lastY: 0
                    onActiveTranslationChanged: if (active) {
                        lastX = activeTranslation.x;
                        lastY = activeTranslation.y;
                    }
                }
            }
        }
    }

    // Shared body for everything that isn't the calendar. No backing and no
    // frame: a module is its own art, straight on the panel.
    component Pane: Item {
        id: pane

        // When set, the art keeps this shape instead of filling the cell. The
        // two paper sheets are portrait.
        property real contentAspect: 0
        default property alias content: holder.data

        Item {
            id: holder
            anchors.centerIn: parent
            width: parent.width - 8
            height: pane.contentAspect > 0 ? Math.min(parent.height - 8, width / pane.contentAspect) : parent.height - 8
        }
    }

    Component {
        id: calendarModule

        Calendar {}
    }

    Component {
        id: noteModule

        StickyNote {
            slot: 0
        }
    }

    Component {
        id: note2Module

        StickyNote {
            slot: 1
        }
    }

    Component {
        id: note3Module

        StickyNote {
            slot: 2
        }
    }

    Component {
        id: photoModule

        PhotoShow {}
    }

    Component {
        id: analogModule

        Pane {
            AnalogClock {
                anchors.fill: parent
            }
        }
    }

    Component {
        id: digitalModule

        Pane {
            DigitalClock {
                anchors.fill: parent
            }
        }
    }

    Component {
        id: datecardModule

        Pane {
            contentAspect: 130 / 141

            DateCard {
                anchors.fill: parent
                date: Time.dateTime
            }
        }
    }

    Component {
        id: countdownModule

        Pane {
            contentAspect: 130 / 150

            Countdown {
                anchors.fill: parent
            }

            // Right-click goes straight to the sheet that holds the target
            // date — left-click is already the skin cycler, and the date is
            // the one thing about this module that isn't a skin.
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: settings.open()
            }
        }
    }
}

