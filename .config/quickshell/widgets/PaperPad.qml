import QtQuick

import qs.config

// The sheet the notes and reminders are written on: a pad from the art pack,
// or a plain one drawn here when the pack isn't installed.
Item {
    id: root

    property string pad: Skins.reminderPad

    readonly property var _papers: ({
            yellow: "#fdf3a7",
            blue: "#cfe3fa",
            green: "#d3f2c4",
            pink: "#fbd3e4",
            purple: "#e2d5f7",
            white: "#fbfbf8"
        })

    BorderImage {
        anchors.fill: parent
        visible: Skins.has("reminderpad")
        source: Skins.has("reminderpad") ? Skins.assets + "reminderpad/" + root.pad + ".png" : ""
        border.left: 12
        border.right: 22
        border.top: 14
        border.bottom: 34
    }

    // The same margins the pads leave for their shadow.
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 14
        anchors.topMargin: 3
        anchors.bottomMargin: 16
        visible: !Skins.has("reminderpad")
        radius: 3
        border.width: 1
        border.color: "#40000000"
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.lighter(root._papers[root.pad] ?? root._papers.yellow, 1.04)
            }
            GradientStop {
                position: 1
                color: Qt.darker(root._papers[root.pad] ?? root._papers.yellow, 1.08)
            }
        }
    }
}
