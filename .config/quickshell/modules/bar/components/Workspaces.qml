import QtQuick
import Quickshell.Wayland
import qs.widgets
import qs.services
import qs.config

BarButtonBase {
    id: root

    horizontalPadding: 4
    hoverOpacity: 0

    // Which workspace's segment is currently hovered, -1 for none. Owned
    // here (not per-segment) because the preview popup below is a single
    // shared instance, not one per segment.
    property int hoveredWsId: -1

    // This button has no single click target of its own — each segment
    // handles its own click — so leave onClicked/onRightClicked unset.

    Row {
        id: row
        spacing: 1

        Repeater {
            id: repeater
            model: Workspaces.workspaces

            delegate: Item {
                id: segment

                required property var modelData
                required property int index
                readonly property int wsId: modelData.id
                readonly property bool active: wsId === Workspaces.activeId
                readonly property bool hovered: hoverArea.containsMouse
                readonly property real activeWidthMultiplier: segment.active ? 1.6 : 1

                width: (Settings.bar.height - 8) * activeWidthMultiplier
                height: Settings.bar.height - 8

                Gloss {
                    id: highlight
                    anchors.fill: parent
                    radius: height / 2
                    color: segment.active ? Colors.md3.primary : Colors.md3.on_surface
                    opacity: segment.active ? 1 : (segment.hovered ? 0.12 : 0)

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 120
                        }
                    }
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: segment.wsId
                    color: segment.active ? Colors.md3.on_primary : Colors.md3.on_surface
                    font.pixelSize: 12
                }

                MouseArea {
                    id: hoverArea
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        previewDebounce.stop();
                        root.hoveredWsId = -1;
                        Workspaces.focus(segment.wsId);
                    }

                    onEntered: {
                        previewDebounce.pendingWsId = segment.wsId;
                        previewDebounce.pendingTarget = segment;
                        previewDebounce.restart();
                    }
                    onExited: {
                        previewDebounce.stop();
                        leave.restart();
                    }
                }
            }
        }
    }

    // Debounces the *appearing* edge only — moving across several segments
    // to reach one further along the pill shouldn't flicker a popup open
    // for each one passed over.
    Timer {
        id: previewDebounce
        interval: 200
        property int pendingWsId: -1
        property Item pendingTarget: null
        onTriggered: {
            leave.stop();
            root.hoveredWsId = pendingWsId;
            previewPopup.target = pendingTarget;
        }
    }

    // Long enough to cross the gap between the bar and the previews.
    Timer {
        id: leave
        interval: 250
        onTriggered: if (!previewPopup.hovered)
            root.hoveredWsId = -1
    }

    // Takes the pictures Workspaces.snapshots keeps: one of each window, a
    // moment after it gets the focus.
    Item {
        width: 0
        height: 0
        clip: true

        ScreencopyView {
            id: camera

            property string address: ""

            constraintSize: Qt.size(570, 342)
            layer.enabled: captureSource !== null
            layer.mipmap: true
            onHasContentChanged: if (hasContent)
                develop.restart()
        }

        Timer {
            id: settle
            interval: 1000
            onTriggered: {
                const window = Workspaces.activeWindow;
                camera.captureSource = null;
                camera.address = window?.address ?? "";
                camera.captureSource = window?.toplevel ?? null;
            }
        }

        // The picture arrives a frame after hasContent says so.
        Timer {
            id: develop
            interval: 100
            onTriggered: {
                const address = camera.address;
                camera.grabToImage(grab => {
                    Workspaces.keepSnapshot(address, grab);
                    if (camera.address === address)
                        camera.captureSource = null;
                }, Qt.size(camera.width / 1.5, camera.height / 1.5));
            }
        }

        Connections {
            target: Workspaces
            function onActiveWindowChanged() {
                settle.restart();
            }
        }
        Component.onCompleted: settle.start()
    }

    // Windows 7's taskbar previews: every window of the workspace, live, and
    // a click goes to it.
    PreviewPopup {
        id: previewPopup

        readonly property var windows: root.hoveredWsId !== -1 ? Workspaces.windowsFor(root.hoveredWsId) : []

        open: windows.length > 0
        onHoveredChanged: hovered ? leave.stop() : leave.restart()

        Grid {
            columns: 5
            spacing: 4

            Repeater {
                model: previewPopup.windows

                delegate: WindowPreview {
                    onChosen: root.hoveredWsId = -1
                }
            }
        }
    }
}
