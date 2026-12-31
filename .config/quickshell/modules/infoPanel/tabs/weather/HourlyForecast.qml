import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Item {
    id: root

    property var hourlyForecast: Weather.hourlyForecast
    readonly property bool loading: !hourlyForecast || hourlyForecast.length === 0
    // One placeholder per real slot, so the strip doesn't re-space itself
    // when the fetch lands.
    readonly property var placeholderSlot: ({
            "time": "--:--",
            "tempC": "--",
            "iconName": "weather/aero/default.png"
        })
    readonly property var displayForecast: loading ? Array.from({
            length: Weather.hourlySlots
        }, () => root.placeholderSlot) : hourlyForecast

    Row {
        anchors.fill: parent
        spacing: 8

        Item {
            id: forecastSection

            width: parent.width
            height: parent.height

            Rectangle {
                anchors.fill: parent
                radius: 16
                border.color: Aero.glassRim
                border.width: 1

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Aero.glassTop
                    }

                    GradientStop {
                        position: 1
                        color: Aero.glassBottom
                    }

                }

            }

            Row {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 0

                Repeater {
                    model: root.displayForecast

                    Item {
                        width: parent.width / root.displayForecast.length
                        height: parent.height

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 8

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.time
                                color: Aero.textBright
                                font.pixelSize: 17
                                font.bold: true
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Icon {
                                    anchors.centerIn: parent
                                    name: modelData.iconName || "weather/aero/default.png"
                                    size: 38
                                    // Full-colour artwork — tinting would flatten it.
                                    tint: false
                                    opacity: root.loading ? 0.35 : 1
                                }

                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.tempC + "°C"
                                color: Aero.textMuted
                                font.pixelSize: 16
                                opacity: root.loading ? 0.35 : 1
                            }

                            Row {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 2

                                Icon {
                                    name: "weather/humidity"
                                    size: 15
                                    color: "#85c1dc"
                                    opacity: root.loading ? 0.35 : 1
                                }

                                Text {
                                    text: (modelData.humidity || "--") + "%"
                                    color: Aero.textMuted
                                    font.pixelSize: 15
                                    opacity: root.loading ? 0.35 : 1
                                }

                            }

                        }

                        Rectangle {
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.right: parent.right
                            width: 1
                            visible: index < root.displayForecast.length - 1
                            color: Aero.divider
                        }

                    }

                }

            }

        }
    }
}
