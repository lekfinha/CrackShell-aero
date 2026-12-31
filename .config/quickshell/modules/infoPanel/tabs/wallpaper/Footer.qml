import QtQuick
import qs.config
import qs.widgets

// Left: current wallpaper filename + icon. Right: how many pictures there are,
// and the gear that opens this tab's own settings. The popup itself is owned by
// WallpaperTab, which needs the button as an anchor, hence the alias.
Item {
    id: root

    property string currentWallpaperPath: ""
    readonly property string currentWallpaperName: currentWallpaperPath ? currentWallpaperPath.substring(currentWallpaperPath.lastIndexOf("/") + 1) : "No wallpaper set"

    // Pictures in the open folder, or found.
    property int count: 0

    // The popup lives in WallpaperTab but hangs off this button.
    readonly property alias settingsButton: gear
    property bool settingsOpen: false

    signal settingsRequested

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Rectangle {
            width: 16
            height: 16
            radius: 8
            color: Colors.md3.primary
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.currentWallpaperName
            color: Colors.md3.on_surface
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Text {
        anchors.right: gear.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: Strings.tr("wall.count").arg(root.count)
        color: Colors.md3.on_surface_variant
    }

    Gloss {
        id: gear

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        radius: 13
        color: root.settingsOpen || gearArea.containsMouse ? Colors.md3.surface_container_highest : "transparent"

        Icon {
            anchors.centerIn: parent
            name: "common/settings"
            size: 18
            color: root.settingsOpen ? Colors.md3.primary : Colors.md3.on_surface_variant
        }

        MouseArea {
            id: gearArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.settingsRequested()
        }

        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }
    }
}
