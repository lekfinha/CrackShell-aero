pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.widgets
import qs.config
import qs.services
import "tabs"
import "prefs"

// Singleton so there can only ever be one InfoPanel window in the shell —
// every bar button (wallpaper/media/time/weather/about) reaches this same
// instance via InfoPanel.show(tabIndex) instead of each owning its own
// popup. Import as `import qs.modules.infoPanel`, then call
// `InfoPanel.show(n)` directly — same pattern as Colors/Settings,
// no namespace prefix needed since this folder holds a single singleton type.
Singleton {
    id: root

    // ---- Public API -------------------------------------------------

    // Set by show() right before currentIndex changes, so contentArea's
    // transition handler can tell "this change came from a bar button"
    // apart from "the user clicked a different tab inside the already-open
    // panel" — only the latter should animate. Consumed (reset to false)
    // the moment it's read.
    property bool _suppressNextTransition: false

    function show(tabIndex) {
        if (tabIndex !== currentIndex)
            _suppressNextTransition = true;
        currentIndex = tabIndex;
        panelOpen = true;
    }

    function close() {
        panelOpen = false;
    }

    IpcHandler {
        target: "infoPanel"

        // Matches the tab's stable id first and only then its visible
        // label. The label is translated now, so matching on it alone meant
        // `open 'Wallpaper'` stopped working the moment the shell was set
        // to Spanish — and that's exactly what the SUPER+W and SUPER+M
        // keybinds call. Ids don't move when the language does.
        function open(tab: string) {
            const wanted = tab.toLowerCase();
            for (let i = 0; i < root.tabModel.length; i++) {
                if (root.tabModel[i].id === wanted || root.tabModel[i].label.toLowerCase() === wanted) {
                    if ((i === root.currentIndex && !root.panelOpen) || i !== root.currentIndex)
                        root.show(i);
                    else
                        root.close();
                    return;
                }
            }
        }
    }

    property bool panelOpen: false
    property int currentIndex: 0

    // ---- Panel geometry ----------------------------------------------
    // Still not content-derived — a tab must never resize the panel as its
    // own content loads. But a tab may ASK for a different size in the tab
    // model, declared up front and constant for that tab, and the panel
    // animates between the two when you switch. Weather needs it: its
    // current-conditions card is aspect-locked to its artwork, so the only
    // way to give the daily forecast more room is to give the tab more
    // room. Tabs that say nothing get the default.

    readonly property int defaultPanelWidth: 640
    readonly property int defaultPanelHeight: 420

    readonly property var currentTab: tabModel[currentIndex] ?? ({})
    readonly property int panelWidth: size?.width ?? currentTab.width ?? defaultPanelWidth
    readonly property int panelHeight: size?.height ?? currentTab.height ?? defaultPanelHeight

    // The tabs that aren't one size: a skin's is its art's, and the wallpaper
    // tab's is whatever its edges were dragged to.
    readonly property var size: currentTab.id === "wallpaper" ? clampSize(dragSize ?? Qt.size(Settings.wallpaper.panelWidth, Settings.wallpaper.panelHeight)) : skinSize
    readonly property bool resizable: currentTab.id === "wallpaper"
    // While an edge is being dragged; written to the settings on release.
    property var dragSize: null

    function clampSize(wanted) {
        const screen = popup.screen;
        return Qt.size(Math.max(defaultPanelWidth, Math.min(wanted.width, (screen?.width ?? 1920) - 40)), Math.max(defaultPanelHeight, Math.min(wanted.height, (screen?.height ?? 1080) - Settings.barExtent - 40)));
    }

    // A skin's drawers and windows need somewhere to go. Each skin says how
    // big its art is right now, in its own pixels, and how much to enlarge
    // it; the tab bar, the margins and the side buttons go around that. Not
    // in the tab model: rebuilding that rebuilds the tab bar.
    readonly property var skinArt: {
        const equalizer = Settings.media.skinEqualizer;
        const playlist = Settings.media.skinPlaylist;
        const pane = Settings.media.skinPane;
        switch (Skins.mediaSkin) {
        case "headspace":
            return {
                width: 342 + (equalizer ? 207 : 0) + (playlist ? 211 : 0),
                height: 394,
                scale: 1.066
            };
        case "cerulean":
            return {
                width: 237,
                height: pane ? 412 : 306,
                scale: 1.25
            };
        case "half-life-2":
            return {
                width: 326 + (equalizer || playlist ? 438 : 0),
                height: Math.max(300, (equalizer ? 239 : 0) + (playlist ? 226 : 0)),
                scale: 1
            };
        case "goo":
            return {
                width: 324,
                height: 253,
                scale: 1.4
            };
        case "nfs":
            return {
                width: 300 + (equalizer || playlist ? 361 : 0),
                height: equalizer && playlist ? 398 : 298,
                scale: 1
            };
        case "optik":
            return {
                width: pane ? 446 : 288,
                height: pane ? 378 : 286,
                scale: 1.25
            };
        case "nature":
            return {
                width: 419,
                height: pane ? 473 : 375,
                scale: 1.05
            };
        }
        return null;
    }

    readonly property var skinSize: currentTab.id === "media" && skinArt ? {
        width: Math.max(defaultPanelWidth, Math.round(skinArt.width * skinArt.scale) + 70),
        height: Math.max(defaultPanelHeight, Math.round(skinArt.height * skinArt.scale) + 80)
    } : null

    // ---- Tab model -----------------------------------------------------
    // Single source of truth for both the tab bar and which index maps to
    // which content. Add a tab by adding one entry here.

    readonly property var tabModel: [
        {
            id: "wallpaper",
            label: Strings.tr("panel.tab.wallpaper"),
            icon: "common/wallpaper"
        },
        {
            id: "media",
            label: Strings.tr("panel.tab.media"),
            icon: "common/music"
        },
        {
            id: "about",
            label: Strings.tr("panel.tab.about"),
            icon: "common/about"
        },
        {
            id: "time",
            label: Strings.tr("panel.tab.time"),
            icon: "common/calendar"
        },
        {
            id: "weather",
            label: Strings.tr("panel.tab.weather"),
            // The same artwork the bar's weather button shows, so the tab
            // says what it is outside as well as what it is about. Full
            // colour, so unlike every other tab icon it isn't tinted.
            icon: Weather.current.iconName || "weather/aero/default.png",
            tint: false,
            // Bigger than the rest: five forecast days beside an
            // aspect-locked artwork card don't fit the default 640x420.
            width: 760,
            height: 520
        },
    ]

    // The actual window. DismissablePopup IS a window (a full-screen
    // PanelWindow under the hood, needed for outside-click detection +
    // exclusive keyboard focus for Escape) — it lives as a child of the
    // singleton rather than being the singleton's own root, since a
    // Singleton's root type can't be a window/popup itself.
    DismissablePopup {
        id: popup

        open: root.panelOpen
        onDismissRequested: root.panelOpen = false

        // Screen-centered, using this window's own full-screen width/height.
        // To later position relative to the section a button lives in
        // (left/middle/right), swap this for a passed-in anchorX from
        // show(tabIndex, anchorX) and clamp it to keep the panel on-screen.
        contentX: (width - panel.implicitWidth) / 2 - 8
        contentY: Settings.barAtBottom ? height - Settings.barExtent - panel.implicitHeight : Settings.barExtent

        // A real FocusScope, not just a plain Item — this is what makes
        // "Escape blurs the wallpaper search field, then Escape again
        // closes the panel" work. Per Qt Quick's FocusScope rules, when
        // the item currently holding active focus within a scope clears
        // its own focus (WallpaperSearchBar's TextInput does exactly this
        // on its first Escape), active focus reverts to the nearest
        // enclosing FocusScope — which, without this wrapper, was
        // undefined (InfoPanel had no explicit scope at all), so the
        // second Escape had nowhere reliable to land. Now it lands here.
        FocusScope {
            id: panelFocusScope

            width: root.panelWidth
            height: root.panelHeight
            focus: true

            // So switching to (or away from) a tab that asks for its own
            // size grows the card instead of snapping it.
            Behavior on width {
                enabled: root.dragSize === null
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on height {
                enabled: root.dragSize === null
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            Keys.onEscapePressed: root.close()

            // Not a Keys handler: the keyboard may be on something else here.
            Shortcut {
                sequence: "F11"
                enabled: root.panelOpen && root.tabModel[root.currentIndex]?.id === "media" && mediaTab.overlay === ""
                onActivated: mediaTab.overlay = "visualizer"
            }

            // The edges, to drag. The panel stays centred, so a side moves
            // twice what the pointer does and both sides grow alike. The edge
            // against the bar doesn't move.
            Repeater {
                // side: -1 left, 1 right. far: the edge away from the bar.
                model: [[-1, false], [1, false], [0, true], [-1, true], [1, true]]

                delegate: MouseArea {
                    required property var modelData
                    readonly property int side: modelData[0]
                    readonly property bool far: modelData[1]
                    property point from
                    property size start

                    z: 1
                    visible: root.resizable
                    x: side < 0 ? -8 : side > 0 ? parent.width - 4 : 0
                    y: !far ? 0 : Settings.barAtBottom ? -8 : parent.height - 4
                    width: side === 0 ? parent.width : 12
                    height: far ? 12 : parent.height
                    cursorShape: !far ? Qt.SizeHorCursor : side === 0 ? Qt.SizeVerCursor : (side > 0) !== Settings.barAtBottom ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                    preventStealing: true

                    onPressed: mouse => {
                        from = mapToItem(null, mouse.x, mouse.y);
                        start = Qt.size(root.panelWidth, root.panelHeight);
                    }
                    onPositionChanged: mouse => {
                        const at = mapToItem(null, mouse.x, mouse.y);
                        root.dragSize = root.clampSize(Qt.size(start.width + 2 * side * (at.x - from.x), start.height + (far ? (Settings.barAtBottom ? from.y - at.y : at.y - from.y) : 0)));
                    }
                    onReleased: {
                        if (!root.dragSize)
                            return;
                        Settings.wallpaper.panelWidth = root.dragSize.width;
                        Settings.wallpaper.panelHeight = root.dragSize.height;
                        root.dragSize = null;
                    }
                    onCanceled: root.dragSize = null
                }
            }

            ColumnLayout {
                id: panelContent

                anchors.fill: parent
                spacing: 0

                // ---- Tab bar -------------------------------------------------

                Item {
                    id: tabBar

                    Layout.fillWidth: true
                    Layout.preferredHeight: 60

                    Row {
                        id: tabRow

                        anchors {
                            left: parent.left
                            top: parent.top
                            bottom: parent.bottom
                            right: prefsButton.left
                        }

                        Repeater {
                            id: tabRepeater
                            model: root.tabModel

                            delegate: Item {
                                id: tabDelegate

                                required property var modelData
                                required property int index

                                width: tabRow.width / root.tabModel.length
                                height: tabRow.height

                                readonly property bool selected: index === root.currentIndex

                                // Subtle background tint on hover, independent
                                // of the selected-tab indicator below — margins
                                // keep it from touching neighboring tabs/edges.
                                Gloss {
                                    anchors.fill: parent
                                    topLeftRadius: 16
                                    topRightRadius: 16
                                    color: tabMouse.containsMouse ? Colors.md3.surface_container_high : "transparent"
                                }

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 5

                                    Icon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        name: tabDelegate.modelData.icon
                                        size: 22
                                        tint: tabDelegate.modelData.tint ?? true
                                        color: tabDelegate.selected ? Colors.md3.primary : Colors.md3.on_surface_variant
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: tabDelegate.modelData.label
                                        color: tabDelegate.selected ? Colors.md3.primary : Colors.md3.on_surface
                                        font.bold: tabDelegate.selected
                                        font.pixelSize: 14
                                    }
                                }

                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.currentIndex = tabDelegate.index
                                }
                            }
                        }
                    }

                    // Selected-tab indicator: thicker bar sitting just above
                    // the separator line. Tracks the delegate's real x/width
                    // (read off the Repeater, not the model) and slides
                    // between tabs.
                    Rectangle {
                        id: indicator

                        readonly property Item currentTab: tabRepeater.itemAt(root.currentIndex)

                        height: 3
                        radius: 1.5
                        color: Colors.md3.primary
                        y: tabBar.height - height - 1 // 1px above the separator
                        x: currentTab ? currentTab.x : 0
                        width: currentTab ? currentTab.width : 0

                        function updateGeometry() {
                            const tab = tabRepeater.itemAt(root.currentIndex);
                            if (!tab)
                                return;
                            x = tab.x;
                            width = tab.width;
                        }

                        Component.onCompleted: Qt.callLater(updateGeometry)

                        Connections {
                            target: root
                            function onCurrentIndexChanged() {
                                indicator.updateGeometry();
                            }
                        }

                        Behavior on x {
                            NumberAnimation {
                                duration: 150
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on width {
                            NumberAnimation {
                                duration: 150
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    // Shell-wide settings, in the corner rather than inside
                    // a tab: they aren't about any one of them.
                    PanelIconButton {
                        id: prefsButton

                        anchors {
                            right: parent.right
                            rightMargin: 8
                            verticalCenter: parent.verticalCenter
                        }

                        iconName: "common/settings"
                        checked: prefs.open
                        onClicked: prefs.open = !prefs.open
                    }

                    PreferencesPopup {
                        id: prefs
                        anchorItem: prefsButton
                        onDismissRequested: open = false
                    }

                    // Separator line between the tab bar and content.
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Colors.md3.outline_variant
                    }
                }

                // ---- Content area ----------------------------------------------
                // Fixed size, clipped. All 5 tabs are real sibling items that
                // stay permanently visible: true — switching tabs slides them
                // via x rather than toggling visibility, since imperatively
                // touching .visible mid-animation would permanently break a
                // declarative `visible: root.currentIndex === n` binding (the
                // same one-way-binding rule noted elsewhere in this file, e.g.
                // DismissablePopup's `open`). clip: true on this Item is what
                // actually hides whichever tabs are currently parked
                // off-screen to either side.
                //
                // Wallpaper/Media/Weather stay instantiated at all times (an
                // empty activate()/deactivate() — they were already meant to
                // never reset). About/Time are still Loader-backed and only
                // instantiated while active, via their slot's activate()/
                // deactivate(), which now also gate the actual mount/unmount
                // instead of a currentIndex-driven binding.

                Item {
                    id: contentArea

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 8
                    clip: true

                    // previousIndex is deliberately NOT `property int
                    // previousIndex: root.currentIndex` — that would be a
                    // live binding, and QML re-evaluates dependent bindings
                    // as part of the same synchronous write that changes
                    // root.currentIndex, before this file's Connections
                    // handler below even runs. That meant reading
                    // previousIndex inside the handler already reflected
                    // the NEW index, so fromIndex === toIndex every time
                    // and animateTransition() silently no-op'd via its
                    // early return — content never moved off whatever
                    // slot was active at startup. Plain imperative
                    // assignment (set once in Component.onCompleted, then
                    // only ever updated at the end of the handler) avoids
                    // that entirely.
                    property int previousIndex: 0

                    function slotFor(index) {
                        switch (index) {
                        case 0:
                            return slotWallpaper;
                        case 1:
                            return slotMedia;
                        case 2:
                            return slotAbout;
                        case 3:
                            return slotTime;
                        case 4:
                            return slotWeather;
                        }
                        return null;
                    }

                    // Instantly places `index`'s slot at rest and parks
                    // every other slot off-screen, with no animation — used
                    // for the very first tab shown and for tabs opened via
                    // a bar button (see the suppress-flag handling below).
                    function snapToIndex(index) {
                        outgoingAnim.complete();
                        incomingAnim.complete();

                        for (let i = 0; i < root.tabModel.length; i++) {
                            const slot = slotFor(i);
                            if (!slot)
                                continue;
                            if (i === index) {
                                slot.x = 0;
                                slot.activate();
                            } else {
                                slot.x = width;
                                slot.deactivate();
                            }
                        }
                    }

                    function animateTransition(fromIndex, toIndex) {
                        if (fromIndex === toIndex)
                            return;

                        // Snap any in-flight transition to its resting state
                        // first (rather than leaving a stale target/position
                        // behind) — handles rapid tab clicking cleanly since
                        // this also runs each animation's onStopped cleanup
                        // synchronously before we reassign targets below.
                        outgoingAnim.complete();
                        incomingAnim.complete();

                        const direction = toIndex > fromIndex ? 1 : -1; // 1 = slide left (moving to a later tab), -1 = slide right
                        const outgoing = slotFor(fromIndex);
                        const incoming = slotFor(toIndex);
                        if (!outgoing || !incoming)
                            return;

                        incoming.activate();
                        incoming.x = direction * width;

                        outgoingAnim.target = outgoing;
                        outgoingAnim.from = 0;
                        outgoingAnim.to = -direction * width;

                        incomingAnim.target = incoming;
                        incomingAnim.from = direction * width;
                        incomingAnim.to = 0;

                        outgoingAnim.restart();
                        incomingAnim.restart();
                    }

                    Component.onCompleted: {
                        previousIndex = root.currentIndex;
                        snapToIndex(root.currentIndex);
                    }

                    // The parked slots were pushed off-screen with an
                    // imperative `x = width`, using whatever the width was at
                    // the time. That was safe while the panel was one fixed
                    // size forever; now that a tab can ask for its own, a
                    // grow leaves every parked tab sitting INSIDE the visible
                    // area — their glass stacks on top of the active tab from
                    // the old width rightwards, which reads as a darker band
                    // down the right edge that re-tints with the theme like
                    // any other panel surface.
                    //
                    // Re-park them instead of making x a binding: the
                    // transition animations assign x directly, and a binding
                    // would be destroyed by the first slide anyway.
                    //
                    // snapToIndex, not a loop that skips while a slide is in
                    // flight: switching TO a resizing tab runs the slide and
                    // the resize at the same time, so "skip while animating"
                    // never ran at all — and the slide's own endpoints were
                    // computed from the old width, which parked the outgoing
                    // tab inside the left edge for the same reason. Letting
                    // the slide finish instantly and parking everything
                    // against the new width fixes both. Tabs that are the
                    // same size don't change width, so they still slide.
                    onWidthChanged: snapToIndex(root.currentIndex)

                    Connections {
                        target: root
                        function onCurrentIndexChanged() {
                            if (root._suppressNextTransition) {
                                root._suppressNextTransition = false;
                                contentArea.snapToIndex(root.currentIndex);
                            } else {
                                contentArea.animateTransition(contentArea.previousIndex, root.currentIndex);
                            }
                            contentArea.previousIndex = root.currentIndex;
                        }
                    }

                    NumberAnimation {
                        id: outgoingAnim
                        property: "x"
                        duration: 220
                        easing.type: Easing.OutCubic
                        onStopped: if (target)
                            target.deactivate()
                    }

                    NumberAnimation {
                        id: incomingAnim
                        property: "x"
                        duration: 220
                        easing.type: Easing.OutCubic
                    }

                    Item {
                        id: slotWallpaper
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width

                        function activate() {
                        }
                        function deactivate() {
                        }

                        WallpaperTab {
                            anchors.fill: parent
                        }
                    }

                    Item {
                        id: slotMedia
                        // A skin can be wider than the panel of another tab, and would
                        // peek out from where this one is parked.
                        clip: true
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width

                        function activate() {
                        }
                        function deactivate() {
                        }

                        MediaTab {
                            id: mediaTab
                            anchors.fill: parent
                        }
                    }

                    Item {
                        id: slotAbout
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width

                        function activate() {
                            aboutLoader.active = true;
                        }
                        function deactivate() {
                            aboutLoader.active = false;
                        }

                        Loader {
                            id: aboutLoader
                            anchors.fill: parent
                            active: false
                            sourceComponent: AboutTab {}
                        }
                    }

                    Item {
                        id: slotTime
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width

                        function activate() {
                            timeLoader.active = true;
                        }
                        function deactivate() {
                            timeLoader.active = false;
                        }

                        Loader {
                            id: timeLoader
                            anchors.fill: parent
                            active: false
                            sourceComponent: TimeTab {}
                        }
                    }

                    Item {
                        id: slotWeather
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width

                        function activate() {
                        }
                        function deactivate() {
                        }

                        WeatherTab {
                            anchors.fill: parent
                        }
                    }
                }
            }
        }
    }
}
