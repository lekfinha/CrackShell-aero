import QtQuick
import QtQuick.Controls
import qs.services
import qs.widgets
import qs.config

// Strip of wallpaper thumbnails that scrolls sideways, one folder at a time: the folders in it
// come first, as tiles that open on click. Searching looks through everything
// below the open folder. A click applies a picture; the arrow keys only move the
// highlight, and Enter or the search bar's button applies it (see WallpaperTab,
// which owns the shared "selected" state).
//
// As many rows and columns as fit at a readable size, so a bigger panel shows
// more of them.
Item {
    id: root

    property string selectedWallpaper: ""
    property string filterText: ""

    // The open folder, relative to the wallpaper directory; "" is the top.
    property string folder: ""

    signal wallpaperSelected(string path)
    signal applyRequested

    function openFolder(path) {
        folder = path;
        view.positionViewAtBeginning();
    }

    function isFolder(entry) {
        return entry.endsWith("/");
    }

    // Everything below the open folder.
    readonly property var below: {
        const prefix = folder ? folder + "/" : "";
        return Wallpaper.wallpapers.filter(path => Wallpaper.relativePath(path).startsWith(prefix));
    }

    // Folder path -> { count, cover }, for the folders directly in this one.
    readonly property var folders: {
        const found = {};
        const start = folder ? folder.length + 1 : 0;
        for (const path of below) {
            const relative = Wallpaper.relativePath(path);
            const slash = relative.indexOf("/", start);
            if (slash < 0)
                continue;
            const name = relative.slice(0, slash + 1);
            if (found[name])
                found[name].count += 1;
            else
                found[name] = {
                    count: 1,
                    cover: path
                };
        }
        return found;
    }

    // A folder that was deleted, or that belonged to another directory.
    Connections {
        target: Wallpaper
        function onWallpapersChanged() {
            if (root.folder && root.below.length === 0)
                root.openFolder("");
        }
    }

    readonly property int cellSpacing: 8
    readonly property string currentWallpaperName: Wallpaper.currentWallpaper

    // Folders end in "/" and are relative; pictures are absolute paths.
    readonly property var filteredWallpapers: {
        const start = folder ? folder.length + 1 : 0;
        const needle = root.filterText.toLowerCase();
        if (needle)
            return below.filter(path => Wallpaper.relativePath(path).slice(start).toLowerCase().includes(needle));
        return Object.keys(folders).concat(below.filter(path => Wallpaper.relativePath(path).indexOf("/", start) < 0));
    }

    readonly property int pictureCount: filteredWallpapers.filter(entry => !isFolder(entry)).length

    // ---- Keyboard navigation -----------------------------------------
    focus: true

    Keys.onLeftPressed: moveFocus(-1, 0)
    Keys.onRightPressed: moveFocus(1, 0)
    Keys.onUpPressed: moveFocus(0, -1)
    Keys.onDownPressed: moveFocus(0, 1)
    Keys.onReturnPressed: activate(selectedWallpaper)
    Keys.onEnterPressed: activate(selectedWallpaper)
    Keys.onPressed: event => {
        if (event.key !== Qt.Key_Backspace || !folder)
            return;
        openFolder(folder.split("/").slice(0, -1).join("/"));
        event.accepted = true;
    }

    function activate(entry) {
        if (isFolder(entry))
            openFolder(entry.slice(0, -1));
        else
            applyRequested();
    }

    // The strip fills column by column: down is the next one, right is a whole
    // column further.
    function moveFocus(dx, dy) {
        const last = filteredWallpapers.length - 1;
        if (last < 0)
            return;
        const from = filteredWallpapers.indexOf(selectedWallpaper);
        const to = from < 0 ? 0 : Math.max(0, Math.min(last, from + dx * view.rows + dy));
        wallpaperSelected(filteredWallpapers[to]);
        view.positionViewAtIndex(to, GridView.Contain);
    }

    // Where we are: every step is a way back.
    Row {
        id: path

        anchors.left: parent.left
        anchors.right: rotateHere.left
        anchors.rightMargin: 8
        height: 32
        spacing: 6
        clip: true

        Repeater {
            model: [Wallpaper.directory.replace(/\/+$/, "").split("/").pop()].concat(root.folder ? root.folder.split("/") : [])

            delegate: Text {
                required property string modelData
                required property int index
                readonly property bool last: index === (root.folder ? root.folder.split("/").length : 0)

                height: 26
                verticalAlignment: Text.AlignVCenter

                text: modelData + (last ? "" : "  ›")
                color: last ? Colors.md3.on_surface : stepArea.containsMouse ? Colors.md3.primary : Colors.md3.on_surface_variant
                font.pixelSize: 13
                font.bold: last

                MouseArea {
                    id: stepArea
                    anchors.fill: parent
                    enabled: !parent.last
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        root.forceActiveFocus();
                        root.openFolder(root.folder.split("/").slice(0, parent.index).join("/"));
                    }
                }
            }
        }
    }

    // The slideshow, in the folder on screen and what's inside it.
    AeroButton {
        id: rotateHere

        readonly property bool active: (Settings.wallpaper.slideshow ?? true) && Settings.wallpaper.rotateFolder === root.folder

        anchors.right: parent.right
        height: 26
        checked: active
        iconName: active ? "common/check" : "common/refresh"
        text: Strings.tr(active ? "wall.rotating" : "wall.rotateHere")
        onClicked: {
            root.forceActiveFocus();
            if (active)
                Settings.wallpaper.slideshow = false;
            else
                Wallpaper.rotateIn(root.folder);
        }
    }

    GridView {
        id: view

        readonly property int rows: Math.max(2, Math.floor(height / 150))
        readonly property int columns: Math.max(3, Math.round(width / 225))

        // The cells carry their gap on the right and below; the last ones'
        // falls outside.
        anchors.fill: parent
        anchors.topMargin: path.height
        anchors.rightMargin: -root.cellSpacing
        anchors.bottomMargin: 6

        flow: GridView.FlowTopToBottom
        // Rounded down, or the last row doesn't fit by a fraction.
        cellWidth: Math.floor(width / columns)
        cellHeight: Math.floor(height / rows)
        cacheBuffer: width
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        model: root.filteredWallpapers

        ScrollBar.horizontal: ScrollBar {
            parent: root
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -4
            height: 10
            policy: view.contentWidth > view.width ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }

        // A wheel only turns up and down.
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                const step = event.pixelDelta.y || event.pixelDelta.x || (event.angleDelta.y || event.angleDelta.x) / 120 * view.cellWidth;
                glide.stop();
                glide.to = Math.max(0, Math.min(view.contentWidth - view.width, (glide.wanted ?? view.contentX) - step));
                glide.wanted = glide.to;
                glide.start();
            }
        }

        NumberAnimation {
            id: glide

            // Where a quick turn is heading, so its steps add up.
            property var wanted: null

            target: view
            property: "contentX"
            duration: 160
            easing.type: Easing.OutCubic
            onFinished: wanted = null
        }

        delegate: Item {
            width: view.cellWidth - root.cellSpacing
            height: view.cellHeight - root.cellSpacing / 2

            readonly property bool isSelected: modelData === root.selectedWallpaper
            readonly property bool isCurrent: modelData === root.currentWallpaperName
            readonly property var folderInfo: root.isFolder(modelData) ? root.folders[modelData] ?? null : null
            readonly property string fileName: (folderInfo ? modelData.slice(0, -1) : Wallpaper.relativePath(modelData)).slice(root.folder ? root.folder.length + 1 : 0)

            Column {
                anchors.fill: parent
                spacing: 2

                Item {
                    width: parent.width
                    height: parent.height - fileNameText.height - 2

                    Rectangle {
                        anchors.fill: parent
                        color: Colors.md3.surface_container_lowest
                        radius: 4

                        border.width: (isCurrent || isSelected || mouseArea.containsMouse) ? 4 : 0
                        border.color: isCurrent ? Colors.md3.primary : Colors.md3.tertiary

                        Behavior on border.width {
                            NumberAnimation {
                                duration: 100
                            }
                        }

                        Image {
                            anchors.fill: parent
                            anchors.margins: parent.border.width
                            source: folderInfo ? "file://" + folderInfo.cover : root.isFolder(modelData) ? "" : "file://" + modelData
                            // Thumbnails: the photos can be 5000 px wide.
                            sourceSize.width: 600
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            clip: true
                        }

                        // What tells a folder from a picture: its icon
                        // and how many pictures it holds.
                        Rectangle {
                            visible: folderInfo !== null

                            anchors {
                                left: parent.left
                                right: parent.right
                                bottom: parent.bottom
                                margins: parent.border.width
                            }
                            height: 32
                            color: Qt.rgba(0, 0, 0, 0.6)

                            Icon {
                                anchors.left: parent.left
                                anchors.leftMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                size: 22
                                name: "common/folder-open"
                                color: "white"
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: folderInfo ? folderInfo.count : ""
                                color: "white"
                                font.pixelSize: 13
                            }
                        }

                        Rectangle {
                            visible: isCurrent

                            width: 24
                            height: 24
                            radius: width / 2

                            anchors {
                                top: parent.top
                                right: parent.right
                                topMargin: 6
                                rightMargin: 6
                            }

                            color: Colors.md3.primary

                            Icon {
                                anchors.centerIn: parent
                                size: 14
                                name: "common/check"
                                color: Colors.md3.surface_container_lowest
                            }
                        }
                    }

                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: {
                            // Reclaim keyboard focus on click too — e.g.
                            // after typing in the search field, clicking
                            // a thumbnail directly (without Escape first)
                            // should let arrow keys pick up from here.
                            root.forceActiveFocus();
                            if (!root.isFolder(modelData))
                                root.wallpaperSelected(modelData);
                            root.activate(modelData);
                        }
                    }
                }

                Text {
                    id: fileNameText
                    width: parent.width
                    text: fileName
                    color: Colors.md3.on_surface
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideMiddle
                    font.pixelSize: 12
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: Strings.tr("wall.none")
        color: Colors.md3.on_surface_variant
        visible: root.filteredWallpapers.length === 0
    }
}
