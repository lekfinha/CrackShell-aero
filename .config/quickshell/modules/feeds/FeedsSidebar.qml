import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs.config
import qs.services
import qs.widgets

// The feed sidebar, on the edge the control panel leaves free. Same contract
// as ControlPanel: the caller owns `panelOpen`, and the window covers the
// screen while open so that a click outside closes it.
PanelWindow {
    id: root

    property bool panelOpen: false
    property bool editing: false
    // What counted as new when it was opened, so it stays marked meanwhile.
    property double newSince: 0
    property double now: Date.now()

    signal dismissRequested

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    margins.top: Settings.barTopInset
    margins.bottom: Settings.barBottomInset
    color: "transparent"
    // Has to start unmapped; ControlPanel says why.
    visible: false
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onPanelOpenChanged: {
        if (panelOpen) {
            newSince = Feeds.seen;
            now = Date.now();
            editing = Feeds.sources.length === 0;
            visible = true;
            keys.forceActiveFocus();
        } else {
            Feeds.added = -1;
        }
        Feeds.markSeen();
    }

    function age(date) {
        const min = Math.max(0, Math.floor((root.now - date) / 60000));
        const [n, unit] = min < 60 ? [min, "min"] : min < 1440 ? [Math.floor(min / 60), "h"] : [Math.floor(min / 1440), "d"];
        return Strings.tr("feeds.ago").replace("%1", n + " " + unit);
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.dismissRequested()
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.panelOpen
        onClicked: root.dismissRequested()
    }

    MouseArea {
        anchors.fill: sidebar
    }

    SidebarBase {
        id: sidebar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: implicitWidth
        edge: Qt.LeftEdge
        panelOpen: root.panelOpen
        onClosed: root.visible = false

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Icon {
                    name: "network/rss"
                    size: 22
                }

                Text {
                    Layout.fillWidth: true
                    text: Strings.tr(root.editing ? "feeds.sources" : "feeds.title")
                    color: Colors.md3.on_surface
                    font.pixelSize: 15
                    font.bold: true
                }

                PanelIconButton {
                    id: refreshButton
                    iconName: "common/refresh"
                    enabled: !Feeds.loading && Feeds.sources.length > 0
                    onClicked: Feeds.refresh()

                    RotationAnimator on rotation {
                        running: Feeds.loading && root.visible
                        from: 0
                        to: 360
                        duration: 1200
                        loops: Animation.Infinite
                        onRunningChanged: if (!running)
                            refreshButton.rotation = 0
                    }
                }

                PanelIconButton {
                    iconName: "common/settings"
                    checked: root.editing
                    onClicked: root.editing = !root.editing
                }
            }

            // --- what there is to read -------------------------------------

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.editing && Feeds.items.length === 0
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.Wrap
                text: Strings.tr(Feeds.loading ? "feeds.loading" : Feeds.sources.length ? "feeds.nothing" : "feeds.empty")
                color: Colors.md3.on_surface_variant
                font.pixelSize: 13
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.editing && Feeds.items.length > 0
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                // Nothing is drawn, or downloaded, while it's closed.
                model: root.visible ? Feeds.items : []

                ScrollBar.vertical: ScrollBar {}

                delegate: Item {
                    id: row

                    required property var modelData
                    readonly property bool fresh: modelData.found > root.newSince

                    width: list.width
                    height: 74

                    Gloss {
                        anchors.fill: parent
                        radius: 6
                        color: area.containsMouse ? Colors.md3.primary_container : Colors.md3.surface_container_high
                        opacity: area.containsMouse ? 1 : 0.7
                    }

                    // A photo print: white edge, and the glass over it.
                    Rectangle {
                        id: frame
                        x: 7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 104
                        height: 60
                        radius: 3
                        color: "#f4f4f4"
                        border.color: "#80000000"
                        visible: row.modelData.image !== ""

                        Image {
                            id: picture
                            anchors.fill: parent
                            anchors.margins: 3
                            source: row.modelData.image
                            sourceSize.width: 196
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }

                        Rectangle {
                            anchors.fill: picture
                            anchors.bottomMargin: picture.height / 2
                            gradient: Gradient {
                                GradientStop {
                                    position: 0
                                    color: "#66ffffff"
                                }
                                GradientStop {
                                    position: 1
                                    color: "#14ffffff"
                                }
                            }
                        }
                    }

                    Column {
                        anchors.left: frame.visible ? frame.right : parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 8
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Text {
                            width: parent.width
                            text: row.modelData.title
                            textFormat: Text.PlainText
                            color: area.containsMouse ? Colors.md3.on_primary_container : Colors.md3.on_surface
                            font.pixelSize: 12
                            font.bold: row.fresh
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: row.modelData.source
                            textFormat: Text.PlainText
                            color: area.containsMouse ? Colors.md3.on_primary_container : Colors.md3.primary
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }

                        Text {
                            text: root.age(row.modelData.date)
                            color: area.containsMouse ? Colors.md3.on_primary_container : Colors.md3.on_surface_variant
                            font.pixelSize: 11
                        }
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["xdg-open", row.modelData.link]);
                            root.dismissRequested();
                        }
                    }
                }
            }

            // --- where it comes from ---------------------------------------

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.editing
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    TextField {
                        id: input
                        Layout.fillWidth: true
                        implicitHeight: 28
                        placeholderText: Strings.tr("feeds.hint")
                        placeholderTextColor: Colors.md3.outline
                        color: Colors.md3.on_surface
                        font.pixelSize: 12
                        selectByMouse: true
                        onAccepted: Feeds.add(text)
                        Keys.onEscapePressed: root.dismissRequested()

                        background: Rectangle {
                            radius: 3
                            color: Colors.md3.surface_container_lowest
                            border.width: 1
                            border.color: input.activeFocus ? Colors.md3.primary : Colors.md3.outline_variant
                        }
                    }

                    AeroButton {
                        text: Strings.tr("feeds.add")
                        onClicked: Feeds.add(input.text)
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: Feeds.adding ? Strings.tr("feeds.adding") : Feeds.added < 0 ? "" : Feeds.added === 0 ? Strings.tr("feeds.none") : Strings.tr("feeds.added").replace("%1", Feeds.added)
                    color: !Feeds.adding && Feeds.added === 0 ? Colors.md3.error : Colors.md3.primary
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }

                Connections {
                    target: Feeds
                    function onAddedChanged() {
                        if (Feeds.added > 0)
                            input.clear();
                    }
                }

                AeroButton {
                    Layout.fillWidth: true
                    iconName: "common/folder-open"
                    text: Strings.tr("feeds.import")
                    onClicked: {
                        pick.running = true;
                        // It would sit on top of the file chooser.
                        root.dismissRequested();
                    }
                }

                AeroCheck {
                    Layout.fillWidth: true
                    text: Strings.tr("feeds.shorts")
                    checked: Feeds.shorts
                    onToggled: on => Feeds.setShorts(on)
                }

                ListView {
                    id: sourceList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.visible && root.editing ? Feeds.sources : []

                    ScrollBar.vertical: ScrollBar {}

                    delegate: RowLayout {
                        id: source

                        required property var modelData
                        readonly property bool broken: Feeds.failed.indexOf(modelData.url) >= 0

                        width: sourceList.width - 10
                        height: 28

                        Text {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            text: source.modelData.title + (source.broken ? " \u00b7 " + Strings.tr("feeds.broken") : "")
                            textFormat: Text.PlainText
                            color: source.broken ? Colors.md3.error : Colors.md3.on_surface
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }

                        PanelIconButton {
                            iconName: "common/x"
                            iconSize: 12
                            padding: 5
                            onClicked: Feeds.remove(source.modelData.url)
                        }
                    }
                }
            }
        }
    }

    Process {
        id: pick

        command: ["zenity", "--file-selection", "--title=" + Strings.tr("feeds.import"), "--file-filter=OPML, CSV | *.opml *.xml *.csv"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "")
                Feeds.add(text.replace(/\n$/, ""))
        }
    }
}
