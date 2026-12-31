import QtQuick
import qs.config
import qs.services
import qs.widgets

// The visualiser's menu: what preset is running, how often it changes, and
// a way through all 14,536 of them.
//
// Two pages in one popup rather than two files, because the browser is
// only ever reached from the summary and backs straight out to it — a
// second popup would need its own anchor, its own dismissal and a way to
// hand the chosen preset back.
//
// Everything here goes through Visualizer, which is where the awkwardness
// lives: lactea takes next/previous/shuffle as keystrokes but the interval
// and a named preset only on its command line, so those two restart it.
AnchoredPopup {
    id: root

    panelColor: MediaColors.md3.surface
    panelBorderColor: MediaColors.md3.outline_variant

    property real popupContentWidth: 320

    // "summary" or "browse".
    property string page: "summary"
    property string query: ""
    property bool favouritesOnly: false

    onOpenChanged: {
        if (!open) {
            root.page = "summary";
            root.query = "";
        }
    }

    // Case-insensitive substring over the full relative path, so typing a
    // folder ("cream/Fractal") narrows as well as typing a name. Capped
    // because a bare "e" matches almost everything and a ListView of
    // fourteen thousand delegates is a waste when nobody scrolls past the
    // first screen of a search they're still typing.
    readonly property int resultLimit: 400
    readonly property var results: {
        const all = MilkPresets.names;
        const needle = root.query.toLowerCase();
        const favs = root.favouritesOnly;
        const out = [];
        for (let i = 0; i < all.length && out.length < root.resultLimit; i++) {
            const name = all[i];
            if (favs && !Visualizer.isFavourite(name))
                continue;
            if (needle.length > 0 && name.toLowerCase().indexOf(needle) < 0)
                continue;
            out.push(name);
        }
        return out;
    }

    // --- shared bits --------------------------------------------------------

    component Heading: Text {
        font.bold: true
        font.pixelSize: 13
        color: MediaColors.md3.on_surface
    }

    // A pill that is on or off. The mode row and the favourites filter are
    // both just this.
    component Chip: Gloss {
        id: chip

        property string label: ""
        property bool active: false
        signal clicked

        implicitWidth: chipText.implicitWidth + 18
        implicitHeight: 26
        radius: height / 2
        color: chip.active ? MediaColors.md3.primary_container : (chipArea.containsMouse ? MediaColors.md3.surface_container_highest : "transparent")

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            font.pixelSize: 12
            color: chip.active ? MediaColors.md3.on_primary_container : MediaColors.md3.on_surface_variant
        }

        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    // --- page 1: what's running ---------------------------------------------

    Column {
        id: summary

        visible: root.page === "summary"
        width: root.popupContentWidth
        spacing: 8
        topPadding: 12
        bottomPadding: 12
        leftPadding: 12
        rightPadding: 12

        readonly property real innerWidth: root.popupContentWidth - 24

        // Title and the engine's own switch on one line. The switch is
        // here because the fix for an engine that died is to turn it off
        // and on again, and that shouldn't mean editing config.json.
        Item {
            width: summary.innerWidth
            height: 20

            Heading {
                anchors.verticalCenter: parent.verticalCenter
                text: Strings.tr("viz.title")
            }

            Gloss {
                id: engineSwitch

                readonly property bool on: Settings.media.visualizer ?? false

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 18
                radius: 9
                color: engineSwitch.on ? MediaColors.md3.primary : MediaColors.md3.surface_container_highest

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }

                Gloss {
                    width: 14
                    height: 14
                    radius: 7
                    y: 2
                    x: engineSwitch.on ? parent.width - width - 2 : 2
                    color: engineSwitch.on ? MediaColors.md3.on_primary : MediaColors.md3.on_surface_variant

                    Behavior on x {
                        NumberAnimation {
                            duration: 140
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const next = !engineSwitch.on;
                        Settings.media.visualizer = next;
                        if (next)
                            Visualizer.applyMode();
                        else
                            Visualizer.stop();
                    }
                }
            }
        }

        Text {
            width: summary.innerWidth
            visible: !Visualizer.available
            text: Strings.tr("viz.off")
            wrapMode: Text.WordWrap
            font.pixelSize: 12
            color: MediaColors.md3.on_surface_variant
        }

        // The running preset. Clicking the name is how the browser opens —
        // it's the only control here big enough to be an obvious target,
        // and it's what the name refers to.
        Gloss {
            width: summary.innerWidth
            height: 48
            visible: Visualizer.available
            radius: 6
            color: currentArea.containsMouse ? MediaColors.md3.surface_container_high : MediaColors.md3.surface_container

            MouseArea {
                id: currentArea
                anchors.fill: parent
                anchors.rightMargin: 34
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    MilkPresets.request();
                    root.page = "browse";
                }
            }

            Column {
                anchors {
                    left: parent.left
                    leftMargin: 10
                    right: parent.right
                    rightMargin: 40
                    verticalCenter: parent.verticalCenter
                }
                spacing: 1

                Text {
                    width: parent.width
                    text: Visualizer.presetName || Strings.tr("viz.unknown")
                    font.pixelSize: 12
                    color: MediaColors.md3.on_surface
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: Visualizer.presetCount > 0 ? Visualizer.presetIndex + " / " + Visualizer.presetCount : ""
                    font.pixelSize: 11
                    color: MediaColors.md3.on_surface_variant
                }
            }

            // Favourite, on the running preset.
            Text {
                anchors {
                    right: parent.right
                    rightMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                text: Visualizer.isFavourite(Visualizer.presetPath) ? "♥" : "♡"
                font.pixelSize: 17
                color: Visualizer.isFavourite(Visualizer.presetPath) ? MediaColors.md3.primary : MediaColors.md3.on_surface_variant

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -8
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Visualizer.toggleFavourite(Visualizer.presetPath)
                }
            }
        }

        Row {
            visible: Visualizer.available
            spacing: 6

            PanelIconButton {
                iconName: "media/previous"
                onClicked: Visualizer.previous()
            }
            PanelIconButton {
                iconName: "media/shuffle"
                onClicked: Visualizer.shuffle()
            }
            PanelIconButton {
                iconName: "media/next"
                onClicked: Visualizer.next()
            }
        }

        Heading {
            text: Strings.tr("viz.changes")
            topPadding: 4
        }

        // Three modes, one row. The seconds used to be three chips of
        // their own (10 / 20 / 30) sitting next to the modes, which read
        // as five alternatives when it is really a choice of three with a
        // number attached to one of them.
        //
        // Each writes the mode to config and then asks the service to
        // apply it, which restarts the engine: --duration is a command
        // line flag and there is no other way in.
        Flow {
            width: summary.innerWidth
            spacing: 6

            Chip {
                label: Strings.tr("viz.byTime")
                active: Visualizer.mode === "interval"
                onClicked: {
                    Settings.media.visualizerMode = "interval";
                    Visualizer.applyMode();
                }
            }

            Chip {
                label: Strings.tr("viz.perTrack")
                active: Visualizer.mode === "track"
                onClicked: {
                    Settings.media.visualizerMode = "track";
                    Visualizer.applyMode();
                }
            }

            Chip {
                label: Strings.tr("viz.locked")
                active: Visualizer.mode === "locked"
                onClicked: {
                    Settings.media.visualizerMode = "locked";
                    Visualizer.applyMode();
                }
            }
        }

        // The seconds, only while they mean anything. Stepped rather than
        // typed: the number only has to land somewhere reasonable, and a
        // text field here would want validation, a commit key and a way to
        // back out of a half-typed number.
        //
        // The engine restarts on every change, so the steps commit on a
        // short delay instead of immediately — holding + through 10, 15,
        // 20, 25 would otherwise kill and restart it four times.
        Item {
            id: seconds

            width: summary.innerWidth
            height: visible ? 30 : 0
            visible: Visualizer.mode === "interval"

            readonly property int step: 5
            readonly property int minimum: 5
            readonly property int maximum: 300

            function nudge(by) {
                const now = Settings.media.visualizerInterval ?? 30;
                const next = Math.min(maximum, Math.max(minimum, now + by));
                if (next === now)
                    return;
                Settings.media.visualizerInterval = next;
                commit.restart();
            }

            Timer {
                id: commit
                interval: 900
                onTriggered: Visualizer.applyMode()
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Chip {
                    label: "\u2212"
                    implicitWidth: 30
                    onClicked: seconds.nudge(-seconds.step)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 62
                    horizontalAlignment: Text.AlignHCenter
                    text: (Settings.media.visualizerInterval ?? 30) + " s"
                    font.pixelSize: 12
                    color: MediaColors.md3.on_surface
                }

                Chip {
                    label: "+"
                    implicitWidth: 30
                    onClicked: seconds.nudge(seconds.step)
                }
            }
        }
    }

    // --- page 2: all of them ------------------------------------------------

    Item {
        id: browser

        visible: root.page === "browse"
        width: root.popupContentWidth
        // Zero when hidden, not just invisible: the popup sizes itself to
        // its children's bounds, and an invisible item still has bounds —
        // leaving it at 360 padded the summary page with a page's worth of
        // empty popup underneath it.
        height: visible ? 360 : 0

        readonly property real innerWidth: root.popupContentWidth - 24

        Column {
            id: browserHeader

            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 12
            }
            spacing: 8

            Item {
                width: parent.width
                height: 20

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "‹  " + Strings.tr("viz.back")
                    font.pixelSize: 12
                    color: backArea.containsMouse ? MediaColors.md3.primary : MediaColors.md3.on_surface_variant

                    MouseArea {
                        id: backArea
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.page = "summary"
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: MilkPresets.loading ? Strings.tr("viz.loading") : (root.results.length >= root.resultLimit ? root.resultLimit + "+" : String(root.results.length))
                    font.pixelSize: 11
                    color: MediaColors.md3.on_surface_variant
                }
            }

            Gloss {
                width: parent.width
                height: 30
                radius: 6
                color: MediaColors.md3.surface_container_high

                TextInput {
                    id: search
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: TextInput.AlignVCenter
                    font.pixelSize: 12
                    color: MediaColors.md3.on_surface
                    clip: true

                    onTextChanged: root.query = text
                    Keys.onEscapePressed: root.page = "summary"

                    // Focus follows the page rather than a click, since
                    // opening the browser is itself the request to search.
                    focus: root.page === "browse"

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                        cursorShape: Qt.IBeamCursor
                    }
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text.length === 0
                    text: Strings.tr("viz.search")
                    font.pixelSize: 12
                    color: MediaColors.md3.on_surface_variant
                }
            }

            Chip {
                label: "♥  " + Strings.tr("viz.favourites")
                active: root.favouritesOnly
                onClicked: root.favouritesOnly = !root.favouritesOnly
            }
        }

        ListView {
            anchors {
                top: browserHeader.bottom
                topMargin: 8
                bottom: parent.bottom
                bottomMargin: 8
                left: parent.left
                right: parent.right
                leftMargin: 12
                rightMargin: 12
            }
            clip: true
            model: root.results
            spacing: 1

            delegate: Gloss {
                id: entry

                required property string modelData

                width: ListView.view.width
                height: 34
                radius: 5
                color: entryArea.containsMouse ? MediaColors.md3.surface_container_high : "transparent"

                readonly property bool isCurrent: entry.modelData === Visualizer.presetPath

                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 8
                        right: fav.left
                        rightMargin: 6
                        verticalCenter: parent.verticalCenter
                    }
                    text: entry.modelData
                    font.pixelSize: 11
                    // Heads rather than tails: the folder prefix is shared
                    // by thousands of them and the name at the end is what
                    // tells them apart.
                    elide: Text.ElideLeft
                    color: entry.isCurrent ? MediaColors.md3.primary : MediaColors.md3.on_surface
                }

                Text {
                    id: fav
                    anchors {
                        right: parent.right
                        rightMargin: 8
                        verticalCenter: parent.verticalCenter
                    }
                    text: Visualizer.isFavourite(entry.modelData) ? "♥" : "♡"
                    font.pixelSize: 14
                    color: Visualizer.isFavourite(entry.modelData) ? MediaColors.md3.primary : MediaColors.md3.on_surface_variant

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -7
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Visualizer.toggleFavourite(entry.modelData)
                    }
                }

                MouseArea {
                    id: entryArea
                    anchors.fill: parent
                    anchors.rightMargin: 28
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Visualizer.showPreset(entry.modelData);
                        root.page = "summary";
                    }
                }
            }
        }
    }
}
