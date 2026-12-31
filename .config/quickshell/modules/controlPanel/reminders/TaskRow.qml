import QtQuick

import qs.config
import qs.services
import qs.widgets

// One Super Productivity task on the pad. Read-only: these live in that
// app, and a tick here would be a lie about where the truth is.
//
// Separate from ReminderRow rather than a mode of it. That one is 240 lines
// wired to the local reminder engine — a countdown, a dismiss, a delete —
// and none of it applies to a task owned elsewhere.
Item {
    id: root

    required property var task

    readonly property var children_: SuperProductivity.childrenOf(root.task.id)
    readonly property bool hasChildren: root.children_.length > 0

    signal activated

    implicitHeight: column.implicitHeight + 14

    Rectangle {
        anchors.fill: parent
        color: mouse.containsMouse && root.hasChildren ? Qt.rgba(0, 0, 0, 0.05) : "transparent"
    }

    Column {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 2
        anchors.rightMargin: 4
        spacing: 2

        Row {
            spacing: 6

            Text {
                text: root.task.dueDay
                color: Skins.padOverdue
                font.pixelSize: 11
                font.bold: true
            }

            Text {
                text: root.task.projectName
                color: Skins.padInkSoft
                font.pixelSize: 11
                visible: text.length > 0
            }
        }

        Text {
            width: column.width - (root.hasChildren ? 18 : 0)
            text: root.task.title
            color: Skins.padInk
            font.pixelSize: 13
            elide: Text.ElideRight
        }
    }

    // Only when there's something behind it, so the affordance never lies.
    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.children_.length + " ›"
        color: Skins.padInkSoft
        font.pixelSize: 11
        visible: root.hasChildren
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.hasChildren
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Skins.padRule
    }
}
