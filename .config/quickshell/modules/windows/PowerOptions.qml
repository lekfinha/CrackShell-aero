pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.config
import qs.widgets
import qs.services

// Windows 7's power options: what happens after a while without touching
// anything, on the charger and on the battery. services/Idle.qml obeys it.
AeroWindow {
    id: root

    title: Strings.tr("idle.options")
    iconName: "battery/vertical-charging"
    implicitWidth: 600
    implicitHeight: body.implicitHeight + 33 + 9 + 40

    readonly property var times: [0, 1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 120, 180, 300].map(m => ({
                value: m,
                label: m === 0 ? Strings.tr("idle.never") : m < 60 ? m + " min" : m / 60 + " h"
            }))

    ColumnLayout {
        id: body
        x: 20
        y: 20
        width: parent.width - 40
        spacing: 14

        ColumnLayout {
            spacing: 4

            Text {
                text: Strings.tr("idle.heading")
                color: Colors.md3.primary
                font.pixelSize: 16
            }

            Text {
                Layout.fillWidth: true
                text: Strings.tr("idle.explain")
                color: Colors.md3.on_surface_variant
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: 14
            rowSpacing: 12

            Item {
                Layout.fillWidth: true
            }

            Repeater {
                model: [["battery/vertical-4", "idle.battery"], ["battery/vertical-charging", "idle.plugged"]]

                Row {
                    id: head
                    required property var modelData
                    required property int index
                    // The column in force right now.
                    readonly property bool now: (index === 0) === Idle.onBattery
                    visible: index === 1 || Battery.available
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 6

                    Icon {
                        name: head.modelData[0]
                        size: 24
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Strings.tr(head.modelData[1])
                        color: head.now ? Colors.md3.primary : Colors.md3.on_surface
                        font.pixelSize: 12
                        font.bold: head.now
                    }
                }
            }

            Repeater {
                // Label, then its two lists, flattened into the grid.
                model: ["screenOff", "", "Battery", "Plugged", "lock", "", "Battery", "Plugged", "suspend", "", "Battery", "Plugged"].map((v, i, all) => [all[i - i % 4], v]).filter((v, i) => i % 4)

                Loader {
                    id: cell
                    required property var modelData
                    Layout.fillWidth: modelData[1] === ""
                    visible: modelData[1] !== "Battery" || Battery.available
                    sourceComponent: modelData[1] === "" ? label : choice

                    Component {
                        id: label

                        Row {
                            spacing: 10

                            Icon {
                                name: ({
                                        screenOff: "common/monitor-off",
                                        lock: "common/lock",
                                        suspend: "power/suspend"
                                    })[cell.modelData[0]]
                                size: 24
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Strings.tr("idle." + cell.modelData[0])
                                color: Colors.md3.on_surface
                                font.pixelSize: 13
                            }
                        }
                    }

                    Component {
                        id: choice

                        AeroCombo {
                            readonly property string key: cell.modelData[0] + (cell.modelData[1] === "Battery" ? "Battery" : "")
                            implicitWidth: 140
                            options: root.times
                            current: Settings.idle[key]
                            onSelected: v => Settings.idle[key] = v
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Colors.md3.outline_variant
        }

        AeroCheck {
            Layout.fillWidth: true
            text: Strings.tr("idle.respectVideo")
            checked: Settings.idle.respectVideo
            onToggled: on => Settings.idle.respectVideo = on
        }

        AeroCheck {
            Layout.fillWidth: true
            text: Strings.tr("idle.lockOnSleep")
            checked: Settings.idle.lockOnSleep
            onToggled: on => Settings.idle.lockOnSleep = on
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 8

            AeroButton {
                iconName: "common/lock"
                text: Strings.tr("idle.lockNow")
                onClicked: Idle.lock()
            }

            AeroButton {
                primary: true
                text: Strings.tr("common.close")
                onClicked: root.dismissed()
            }
        }
    }
}
