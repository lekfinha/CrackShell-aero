pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

import qs.config
import qs.widgets
import qs.services

// Windows 7's task manager over /proc: programs, processes, performance and
// network. Everything it shows comes from services/Processes.qml, which only
// reads while this window is open.
AeroWindow {
    id: root

    title: Strings.tr("stats.taskManager")
    iconName: "hardware/cpu"
    implicitWidth: 600
    implicitHeight: 660
    minimumSize: Qt.size(460, 420)

    property string tab: "processes"

    Component.onCompleted: Processes.active = true
    Component.onDestruction: Processes.active = false

    function size(bytes) {
        return bytes >= 1024 * 1024 * 1024 ? (bytes / 1024 / 1024 / 1024).toFixed(2) + " GB" : bytes >= 10 * 1024 * 1024 ? Math.round(bytes / 1024 / 1024) + " MB" : (bytes / 1024 / 1024).toFixed(1) + " MB";
    }

    function duration(seconds) {
        const two = n => String(n).padStart(2, "0");
        const s = Math.floor(seconds);
        return Math.floor(s / 86400) + ":" + two(Math.floor(s / 3600) % 24) + ":" + two(Math.floor(s / 60) % 60) + ":" + two(s % 60);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        anchors.bottomMargin: 0
        spacing: 0

        AeroTabs {
            Layout.leftMargin: 4
            options: ["apps", "processes", "performance", "network"].map(id => ({
                        value: id,
                        label: Strings.tr("tm." + id)
                    }))
            value: root.tab
            onSelected: v => root.tab = v
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: -1
            color: Colors.md3.surface_container
            border.width: 1
            border.color: Colors.md3.outline_variant

            Loader {
                anchors.fill: parent
                anchors.margins: 10
                sourceComponent: ({
                        apps: apps,
                        processes: processes,
                        performance: performance,
                        network: network
                    })[root.tab]
            }
        }

        // --- status bar ---------------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 30
            spacing: 10

            Repeater {
                model: [Strings.tr("tm.processes") + ": " + (Processes.data?.procs.length ?? 0), Strings.tr("tm.cpuUse") + ": " + Math.round(Processes.cpu) + " %", Strings.tr("tm.physical") + ": " + Math.round(Processes.mem) + " %"]

                RowLayout {
                    id: status
                    required property string modelData
                    required property int index
                    spacing: 10

                    Rectangle {
                        visible: status.index > 0
                        implicitWidth: 1
                        implicitHeight: 14
                        color: Colors.md3.outline_variant
                    }

                    Text {
                        text: status.modelData
                        color: Colors.md3.on_surface_variant
                        font.pixelSize: 11
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }

    // A row of either list: striped, and glossy blue when picked.
    component ListRow: Gloss {
        id: listRow

        property bool picked: false
        property bool odd: false
        signal clicked
        signal doubleClicked

        width: ListView.view?.width ?? 0
        height: 24
        radius: 3
        shine: picked || rowArea.containsMouse ? 1 : 0
        color: picked ? Colors.md3.primary_container : rowArea.containsMouse ? Colors.md3.surface_container_highest : odd ? Colors.md3.surface_container_low : "transparent"
        border.width: picked ? 1 : 0
        border.color: Colors.md3.primary

        MouseArea {
            id: rowArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: listRow.clicked()
            onDoubleClicked: listRow.doubleClicked()
        }
    }

    // The program's own icon, or the blank window Windows gives to those
    // that have none.
    component AppIcon: Icon {
        property string program: ""
        readonly property string found: program ? (DesktopEntries.byId(program) ?? DesktopEntries.heuristicLookup(program))?.icon ?? "" : ""
        anchors.verticalCenter: parent.verticalCenter
        systemIcon: found
        name: "common/window"
    }

    component Cell: Text {
        color: Colors.md3.on_surface
        font.pixelSize: 12
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        height: 24
    }

    // --- programs ---------------------------------------------------------
    Component {
        id: apps

        ColumnLayout {
            id: appsPage

            property var picked: null
            spacing: 10

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ToplevelManager.toplevels

                delegate: ListRow {
                    id: appRow
                    required property var modelData
                    required property int index

                    height: 30
                    odd: index % 2 === 1
                    picked: appsPage.picked === modelData
                    onClicked: appsPage.picked = modelData
                    onDoubleClicked: modelData.activate()

                    AppIcon {
                        x: 8
                        size: 20
                        program: appRow.modelData.appId
                    }

                    Cell {
                        x: 36
                        height: parent.height
                        width: parent.width - x - 8
                        text: appRow.modelData.title || appRow.modelData.appId
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8

                AeroButton {
                    enabled: appsPage.picked !== null
                    text: Strings.tr("tm.endTask")
                    onClicked: {
                        appsPage.picked.close();
                        appsPage.picked = null;
                    }
                }

                AeroButton {
                    enabled: appsPage.picked !== null
                    text: Strings.tr("tm.switchTo")
                    onClicked: appsPage.picked.activate()
                }
            }
        }
    }

    // --- processes --------------------------------------------------------
    Component {
        id: processes

        ColumnLayout {
            id: page

            property string sortKey: "cpu"
            property bool descending: true
            property bool everyone: false
            // By pid *and* start time: a pid can be handed to someone else.
            property string picked: ""
            // The one waiting for its second click, and the ones that were
            // asked and are still here.
            property string confirming: ""
            property var asked: []

            readonly property var columns: [
                {
                    key: "name",
                    label: Strings.tr("tm.col.name"),
                    width: 170
                },
                {
                    key: "pid",
                    label: "PID",
                    width: 62
                },
                {
                    key: "cpu",
                    label: "CPU",
                    width: 48
                },
                {
                    key: "memory",
                    label: Strings.tr("tm.col.memory"),
                    width: 82
                },
                {
                    key: "args",
                    label: Strings.tr("tm.col.command"),
                    width: 0
                }
            ]

            readonly property var rows: {
                const key = page.sortKey, way = page.descending ? -1 : 1;
                return (Processes.data?.procs ?? []).filter(p => !p.kernel && (page.everyone || p.uid === Processes.ownUid)).sort((a, b) => {
                    const c = typeof a[key] === "string" ? a[key].localeCompare(b[key]) : a[key] - b[key];
                    return c * way || a.pid - b.pid;
                });
            }
            readonly property var target: rows.find(p => p.key === page.picked) ?? null

            function end() {
                if (!page.target)
                    return;
                if (page.confirming !== page.picked) {
                    page.confirming = page.picked;
                    return;
                }
                const again = page.asked.indexOf(page.picked) >= 0;
                Processes.end(page.target.pid, again);
                page.asked = [...page.asked, page.picked];
                page.confirming = "";
            }

            spacing: 8

            Row {
                id: header
                Layout.fillWidth: true

                Repeater {
                    model: page.columns

                    Gloss {
                        id: head
                        required property var modelData
                        width: modelData.width || header.width - 170 - 62 - 48 - 82
                        height: 24
                        color: headArea.containsMouse ? Colors.md3.primary_container : Colors.md3.surface_container_highest
                        border.width: 1
                        border.color: Colors.md3.outline_variant

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 4
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            text: head.modelData.label
                            color: Colors.md3.on_surface
                            font.pixelSize: 12
                        }

                        // Windows 7 puts the sort arrow over the name.
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: -2
                            visible: page.sortKey === head.modelData.key
                            text: page.descending ? "▾" : "▴"
                            color: Colors.md3.primary
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: headArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                if (page.sortKey === head.modelData.key)
                                    page.descending = !page.descending;
                                else {
                                    page.sortKey = head.modelData.key;
                                    page.descending = head.modelData.key === "cpu" || head.modelData.key === "memory";
                                }
                            }
                        }
                    }
                }
            }

            ListView {
                id: table
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: -8
                clip: true
                focus: true
                boundsBehavior: Flickable.StopAtBounds
                Keys.onDeletePressed: page.end()

                // Positions, not processes: the rows stay put and only what
                // they say changes, so the list doesn't jump every second.
                model: ScriptModel {
                    values: page.rows.map((_, i) => i)
                }

                delegate: ListRow {
                    id: procRow
                    required property int modelData
                    readonly property var proc: page.rows[modelData] ?? null

                    odd: modelData % 2 === 1
                    picked: proc !== null && proc.key === page.picked
                    onClicked: {
                        page.picked = proc.key;
                        page.confirming = "";
                        table.forceActiveFocus();
                    }

                    AppIcon {
                        x: 6
                        size: 16
                        program: procRow.proc?.name ?? ""
                    }

                    Cell {
                        x: 28
                        width: 138
                        text: procRow.proc?.name ?? ""
                    }

                    Cell {
                        x: 178
                        width: 50
                        text: procRow.proc?.pid ?? ""
                        color: Colors.md3.on_surface_variant
                    }

                    Cell {
                        x: 232
                        width: 40
                        horizontalAlignment: Text.AlignRight
                        text: String(Math.round(procRow.proc?.cpu ?? 0)).padStart(2, "0")
                    }

                    Cell {
                        x: 280
                        width: 74
                        horizontalAlignment: Text.AlignRight
                        text: root.size(procRow.proc?.memory ?? 0)
                    }

                    Cell {
                        x: 372
                        width: parent.width - x - 6
                        text: procRow.proc?.args ?? ""
                        color: Colors.md3.on_surface_variant
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                AeroCheck {
                    text: Strings.tr("tm.everyone")
                    checked: page.everyone
                    onToggled: on => page.everyone = on
                }

                Item {
                    Layout.fillWidth: true
                }

                AeroButton {
                    readonly property bool again: page.asked.indexOf(page.picked) >= 0
                    enabled: page.target !== null && page.target.uid === Processes.ownUid
                    primary: page.confirming !== "" && page.confirming === page.picked
                    text: primary ? Strings.tr("tm.sure").replace("%1", page.target?.name ?? "") : Strings.tr(again && enabled ? "tm.force" : "tm.endProcess")
                    onClicked: page.end()
                }
            }
        }
    }

    component Titled: ColumnLayout {
        property alias text: titleText.text
        spacing: 3

        Text {
            id: titleText
            color: Colors.md3.on_surface_variant
            font.pixelSize: 11
        }
    }

    // --- performance ------------------------------------------------------
    Component {
        id: performance

        ColumnLayout {
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Titled {
                    Layout.fillWidth: false
                    text: Strings.tr("tm.cpuUse")

                    AeroMeter {
                        Layout.preferredWidth: 84
                        Layout.fillHeight: true
                        value: Processes.cpu
                    }
                }

                Titled {
                    text: Strings.tr("tm.cpuHistory")

                    // One tube per core, as it always was.
                    RowLayout {
                        spacing: 3

                        Repeater {
                            model: Math.max(1, Processes.cpuHistory.length - 1)

                            AeroGraph {
                                required property int index
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                values: Processes.cpuHistory[index + 1] ?? []
                                tick: Processes.tick
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Titled {
                    Layout.fillWidth: false
                    text: Strings.tr("tm.memory")

                    AeroMeter {
                        Layout.preferredWidth: 84
                        Layout.fillHeight: true
                        value: Processes.mem
                        text: (Processes.memUsed / 1024 / 1024 / 1024).toFixed(2) + " GB"
                        lit: "#4fd2ff"
                    }
                }

                Titled {
                    text: Strings.tr("tm.memHistory")

                    AeroGraph {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        values: Processes.memHistory
                        tick: Processes.tick
                        line: "#4fd2ff"
                        grid: "#0b4a5e"
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                component Facts: Gloss {
                    id: facts
                    property string title: ""
                    property var rows: []

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: factColumn.implicitHeight + 16
                    radius: 5
                    shine: 0.6
                    color: Colors.md3.surface_container_high
                    border.width: 1
                    border.color: Colors.md3.outline_variant

                    Column {
                        id: factColumn
                        x: 10
                        y: 8
                        width: parent.width - 20
                        spacing: 3

                        Text {
                            text: facts.title
                            color: Colors.md3.primary
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Repeater {
                            model: facts.rows

                            Item {
                                id: fact
                                required property var modelData
                                width: factColumn.width
                                height: 15

                                Text {
                                    text: fact.modelData[0]
                                    color: Colors.md3.on_surface_variant
                                    font.pixelSize: 11
                                }

                                Text {
                                    anchors.right: parent.right
                                    text: fact.modelData[1]
                                    color: Colors.md3.on_surface
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }

                Facts {
                    title: Strings.tr("tm.physicalMb")
                    rows: [[Strings.tr("tm.total"), root.size(Processes.memTotal)], [Strings.tr("tm.cached"), root.size(Processes.data?.mem.Cached ?? 0)], [Strings.tr("tm.available"), root.size(Processes.data?.mem.MemAvailable ?? 0)], [Strings.tr("tm.free"), root.size(Processes.data?.mem.MemFree ?? 0)]]
                }

                Facts {
                    title: Strings.tr("tm.system")
                    rows: [[Strings.tr("tm.threads"), Processes.data?.threads ?? 0], [Strings.tr("tm.processes"), Processes.data?.procs.length ?? 0], [Strings.tr("tm.uptime"), root.duration(Processes.data?.uptime ?? 0)], [Strings.tr("tm.temperature"), Math.round(SystemStats.temperature) + " °C"]]
                }
            }
        }
    }

    // --- network ----------------------------------------------------------
    Component {
        id: network

        ColumnLayout {
            id: netPage

            // Only the adapters that have carried anything, unless none has.
            readonly property var adapters: {
                const all = Processes.data?.net ?? [];
                const used = all.filter(n => n.total > 0);
                return used.length ? used : all;
            }
            spacing: 10

            Repeater {
                model: netPage.adapters.length

                Titled {
                    id: adapter
                    required property int index
                    readonly property var now: netPage.adapters[index] ?? ({
                            name: "",
                            down: 0,
                            up: 0,
                            total: 0
                        })
                    readonly property var past: Processes.netHistory[now.name] ?? ({
                            down: [],
                            up: []
                        })

                    text: now.name

                    AeroGraph {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        values: adapter.past.down
                        values2: adapter.past.up
                        // Full scale is the busiest moment in sight, but
                        // never so little that idle chatter looks like a peak.
                        maximum: Math.max(10240, ...adapter.past.down, ...adapter.past.up) * 1.1
                        tick: Processes.tick

                        Text {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 5
                            text: Network.formatRate(parent.maximum)
                            color: "#a0ffb0"
                            font.pixelSize: 10
                        }
                    }

                    RowLayout {
                        spacing: 16

                        Repeater {
                            model: [["#35ff4a", Strings.tr("net.usage.download"), adapter.now.down], ["#ffd23a", Strings.tr("net.usage.upload"), adapter.now.up]]

                            Row {
                                id: legend
                                required property var modelData
                                spacing: 6

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14
                                    height: 3
                                    color: legend.modelData[0]
                                }

                                Text {
                                    text: legend.modelData[1] + ": " + Network.formatRate(legend.modelData[2])
                                    color: Colors.md3.on_surface
                                    font.pixelSize: 11
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            text: Strings.tr("tm.sinceBoot") + ": " + root.size(adapter.now.total)
                            color: Colors.md3.on_surface_variant
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }
    }
}
