import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.widgets

// ReminderFooter
// ---------------
// Bottom bar for the reminders section: live count on the left, a
// button to create a new reminder on the right. Reads Reminders.count
// directly rather than taking it as a prop — same reasoning
// WifiSection/BluetoothSection read their services directly instead of
// having state handed down to them.
//
// addRequested() is emitted but not yet connected to anything real —
// the creation popup is step 5. RemindersSection just needs to route
// this signal to it once that exists.

Item {
    id: root

    implicitHeight: 32

    signal addRequested
    signal previous
    signal next

    property string pageLabel: ""
    property int count: Reminders.count
    property bool canAdd: true

    // Page name and count on the left, with arrows to walk the pages. The
    // pad can't grow to fit everything — it's a fixed sheet, and stretching
    // it warps the paper — so it turns pages instead.
    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "‹"
            color: Skins.padInkSoft
            font.pixelSize: 15

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: root.previous()
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Skins.padInkSoft
            font.pixelSize: 12
            text: root.pageLabel.length > 0 ? `${root.pageLabel} · ${root.count}` : (root.count === 1 ? Strings.tr("rem.one") : `${root.count} ${Strings.tr("rem.many")}`)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "›"
            color: Skins.padInkSoft
            font.pixelSize: 15

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: root.next()
            }
        }
    }

    Item {
        id: addButton
        visible: root.canAdd
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 28
        implicitWidth: width
        implicitHeight: height
        property bool hovered: addMouse.containsMouse

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#20000000"
            opacity: addMouse.containsMouse ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }
        }

        Icon {
            anchors.centerIn: parent
            name: "actions/circle-plus"
            size: 16
            color: Skins.padInk
        }

        MouseArea {
            id: addMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.addRequested()
        }
    }

    Tooltip {
        target: addButton
        text: Strings.tr("rem.new")
        edge: Edges.Top
    }
}
