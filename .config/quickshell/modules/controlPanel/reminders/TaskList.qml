import QtQuick

import qs.config
import qs.widgets

// The task pages of the pad: a scrolling list of TaskRows, with a back
// link when drilled into one task's subtasks.
Item {
    id: root

    property var tasks: []
    // Non-empty while showing one task's subtasks.
    property string heading: ""

    signal opened(var task)
    signal back

    Item {
        id: backLink

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.heading.length > 0 ? 22 : 0
        visible: height > 0

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            text: "‹ " + root.heading
            color: Skins.padInkSoft
            font.pixelSize: 12
            font.bold: true
            elide: Text.ElideRight
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.back()
        }
    }

    Text {
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: Strings.tr("rem.noTasks")
        color: Skins.padInkSoft
        font.pixelSize: 12
        visible: listView.count === 0
    }

    ListView {
        id: listView

        anchors.top: backLink.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.tasks

        delegate: TaskRow {
            required property var modelData

            width: listView.width
            task: modelData
            onActivated: root.opened(modelData)
        }
    }
}
