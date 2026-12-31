import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Item {
    id: root

    readonly property var forecast: Weather.dailyForecast
    readonly property bool loading: !forecast || forecast.length === 0
    // As many rows as Weather.dailyDays, so the list doesn't visibly
    // re-space itself the moment the real forecast lands.
    readonly property var placeholderForecast: [{
        "dayName": Strings.tr("weather.today")
    }, {
        "dayName": Strings.tr("weather.tomorrow")
    }, {
        "dayName": "---"
    }, {
        "dayName": "---"
    }, {
        "dayName": "---"
    }]

    function fmt(value) {
        return (value === undefined || value === null || isNaN(value)) ? "--°" : Math.round(value) + "°";
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        Text {
            text: Strings.tr("weather.daily")
            color: Aero.textBright
            font.pixelSize: 18
            font.bold: true
        }

        ListView {
            id: forecastList

            readonly property int rowCount: Math.max(count, 1)

            Layout.fillWidth: true
            Layout.fillHeight: true
            model: root.loading ? root.placeholderForecast : root.forecast
            interactive: false
            spacing: 8
            clip: true

            delegate: Item {
                readonly property bool placeholder: root.loading
                readonly property bool isToday: index === 0

                width: ListView.view.width
                height: (forecastList.height - (forecastList.rowCount - 1) * forecastList.spacing) / forecastList.rowCount

                Row {
                    anchors.fill: parent

                    Text {
                        width: parent.width - iconRow.width
                        anchors.verticalCenter: parent.verticalCenter
                        text: placeholder ? modelData.dayName : (isToday ? Strings.tr("weather.today") : modelData.dayName)
                        color: Aero.textBright
                        opacity: placeholder ? 0.35 : 1
                        font.pixelSize: 16
                        font.bold: isToday
                    }

                    Row {
                        id: iconRow

                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 14

                        RowLayout {
                            spacing: 2

                            Icon {
                                Layout.alignment: Qt.AlignVCenter
                                name: "weather/humidity"
                                size: 20
                                color: "#85c1dc"
                                opacity: placeholder ? 0.35 : 1
                            }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: placeholder ? "--%" : (modelData.humidity || "--") + "%"
                                color: Aero.textBright
                                opacity: placeholder ? 0.5 : 1
                                font.pixelSize: 14
                            }

                        }

                        Icon {
                            name: placeholder ? "weather/aero/default.png" : modelData.iconName
                            size: 26
                            // Full-colour artwork — tinting would flatten it.
                            tint: false
                            opacity: placeholder ? 0.35 : 1
                        }

                        Text {
                            width: 24
                            horizontalAlignment: Text.AlignRight
                            text: placeholder ? "--°" : root.fmt(modelData.maxTempC)
                            color: Aero.textBright
                            opacity: placeholder ? 0.5 : 1
                            font.pixelSize: 16
                            font.bold: true
                        }

                        Text {
                            width: 24
                            horizontalAlignment: Text.AlignRight
                            text: placeholder ? "--°" : root.fmt(modelData.minTempC)
                            color: Aero.textMuted
                            opacity: placeholder ? 0.5 : 1
                            font.pixelSize: 16
                        }

                    }

                }

            }

        }

    }

}
