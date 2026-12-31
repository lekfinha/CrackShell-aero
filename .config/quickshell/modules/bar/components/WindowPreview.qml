import QtQuick
import Quickshell.Wayland

import qs.config
import qs.services
import qs.widgets

// One window in the workspace previews: icon and title over a live picture
// of it. It only exists, and so only captures, while the previews are open.
Gloss {
    id: root

    // { title, iconName, toplevel } — see Workspaces.windowsFor(). No
    // toplevel on i3 and sway, where the icon stands in for the picture.
    required property var modelData

    signal chosen

    width: 206
    height: 150
    radius: 6
    color: area.containsMouse ? Qt.alpha(Colors.md3.primary, 0.35) : "transparent"
    border.width: area.containsMouse ? 1 : 0
    border.color: Qt.alpha(Colors.md3.primary, 0.8)

    Icon {
        id: icon
        x: 8
        y: 6
        size: 16
        appId: root.modelData.iconName
        systemIconFallback: "application-x-executable"
    }

    Text {
        anchors.left: icon.right
        anchors.leftMargin: 6
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: icon.verticalCenter
        text: root.modelData.title
        color: Colors.md3.on_surface
        font.pixelSize: 12
        elide: Text.ElideRight
    }

    Item {
        anchors.fill: parent
        anchors.margins: 8
        anchors.topMargin: 28

        Image {
            id: snapshot
            anchors.fill: parent
            visible: !capture.hasContent
            source: Workspaces.snapshots[root.modelData.address]?.url ?? ""
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }

        Icon {
            anchors.centerIn: parent
            visible: !capture.hasContent && snapshot.status !== Image.Ready
            size: 48
            appId: root.modelData.iconName
            systemIconFallback: "application-x-executable"
        }

        ScreencopyView {
            id: capture
            anchors.centerIn: parent
            // Taken at three times the size and shrunk through mipmaps: straight
            // down from a full screen, text turns to noise.
            constraintSize: Qt.size(parent.width * 3, parent.height * 3)
            scale: 1 / 3
            layer.enabled: true
            layer.mipmap: true
            layer.smooth: true
            captureSource: root.modelData.toplevel ?? null
            live: true
        }

        Rectangle {
            anchors.centerIn: parent
            width: capture.width / 3
            height: capture.height / 3
            visible: capture.hasContent
            color: "transparent"
            border.width: 1
            border.color: "#80000000"
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Workspaces.focusWindow(root.modelData);
            root.chosen();
        }
    }
}
