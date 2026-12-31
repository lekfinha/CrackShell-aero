// Left part of the Weather tab's top section — current conditions.
// Laid out after the Windows 7 / Foreca weather gadget this shell's weather
// styling is modelled on: the condition artwork bleeds across a dark glass
// panel, and every reading is right-aligned over it in light type — big
// temperature first, then condition, high/low, and the location.

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.widgets

// The palette here is deliberately NOT taken from the generated theme. The
// artwork is fixed full-colour (white clouds, yellow sun, blue rain) and
// only reads on a dark ground, so the panel commits to one, and the text
// colours are chosen against that rather than against matugen's surface.
Item {
    id: root

    // The suggestion list hangs out below this card and over whatever is
    // underneath, so WeatherTab has to lift the whole card while it's open —
    // z only orders items against their own siblings.
    readonly property bool searching: suggestions.visible

    readonly property var current: Weather.current
    readonly property bool loading: !current

    // Weather.current starts as an empty object before the first
    // fetch resolves, so every field access below is potentially
    // undefined — this formats a value defensively with a placeholder
    // rather than showing "undefined" or "NaN" during that window.
    function fmt(value, unit) {
        return (value === undefined || value === null || isNaN(value)) ? ("--" + unit) : (Math.round(value) + unit);
    }

    function windDir8(dir) {
        const map = {
            "N": "N",
            "NNE": "NE",
            "NE": "NE",
            "ENE": "NE",
            "E": "E",
            "ESE": "SE",
            "SE": "SE",
            "SSE": "SE",
            "S": "S",
            "SSW": "SW",
            "SW": "SW",
            "WSW": "SW",
            "W": "W",
            "WNW": "NW",
            "NW": "NW",
            "NNW": "NW"
        };
        return map[dir] || "--";
    }

    function windArrow(dir8) {
        switch (dir8) {
        case "N":
            return "↑";
        case "NE":
            return "↗";
        case "E":
            return "→";
        case "SE":
            return "↘";
        case "S":
            return "↓";
        case "SW":
            return "↙";
        case "W":
            return "←";
        case "NW":
            return "↖";
        default:
            return "•";
        }
    }

    Rectangle {
        // ---- readings, right-aligned over the artwork --------------------
        // ---- secondary readings, along the bottom ------------------------
        // The gadget has no equivalent row; it goes here rather than in a
        // side column so the artwork keeps the whole upper area.

        id: panel

        anchors.fill: parent
        radius: 12
        clip: true
        border.color: Aero.glassRim
        border.width: 1

        // Condition artwork. Cropped from the top-left, which is where the
        // source illustrations put their subject — the rest of each frame is
        // transparent, so the glass shows through around it.
        Image {
            anchors.fill: parent
            source: Skins.has("weather/art") && root.current.artName ? "file://" + Quickshell.shellDir + "/assets/icons/" + root.current.artName : ""
            fillMode: Image.PreserveAspectCrop
            horizontalAlignment: Image.AlignLeft
            verticalAlignment: Image.AlignTop
            sourceSize.width: width * 2
            smooth: true
            asynchronous: true
            opacity: root.loading ? 0.3 : 1
        }

        // Without the illustrations, the bar's icon in large.
        Icon {
            visible: !Skins.has("weather/art")
            x: 24
            y: 20
            size: Math.min(parent.height * 0.55, 120)
            tint: false
            name: root.current.iconName || "weather/aero/default.png"
            opacity: root.loading ? 0.3 : 1
        }

        // Keeps the right-hand readings legible whatever the artwork does
        // behind them, without darkening the art on the left.
        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: "transparent"
                }

                GradientStop {
                    position: 0.45
                    color: "transparent"
                }

                GradientStop {
                    position: 1
                    color: Qt.rgba(0, 0, 0, 0.55)
                }

            }

        }

        // The single bright line along the top edge is what reads as glass
        // in this style — the gadget's own frames are built the same way.
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: 1
            color: Aero.highlight
        }

        Column {
            id: readings

            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 14
            spacing: 0

            Text {
                anchors.right: parent.right
                text: root.fmt(root.current.tempC, "°")
                color: Aero.textBright
                font.pixelSize: 46
                // Light, not bold — the reference sets its temperature in a
                // thin face, and bold at this size fights the artwork.
                font.weight: Font.Light
            }

            Text {
                anchors.right: parent.right
                text: root.current.description || ""
                color: Aero.textBright
                font.pixelSize: 15
                horizontalAlignment: Text.AlignRight
            }

            Text {
                anchors.right: parent.right
                topPadding: 2
                text: root.fmt(root.current.maxTempC, "°") + " / " + root.fmt(root.current.minTempC, "°")
                color: Aero.textMuted
                font.pixelSize: 13
            }

        }

        // Click the resolved location name to edit it. Typing searches
        // Open-Meteo for real places and offers them below; arrows move
        // through the list, enter takes the highlighted one.
        //
        // The search exists because the field used to hand whatever you
        // typed straight to wttr.in, which resolves names with its own
        // gazetteer — ask for one Santiago and you can get another. Picking
        // from the list stores coordinates instead of a name, so there is
        // nothing left to misread. Typing a name and pressing enter without
        // picking still works, and goes back to letting wttr.in guess.
        Item {
            id: locationField

            // Set while a suggestion is being clicked, so the blur that the
            // click itself causes doesn't first save the half-typed text.
            property bool picking: false

            anchors.top: readings.bottom
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.topMargin: 6
            width: Math.min(parent.width - 28, 200)
            height: locationText.implicitHeight

            Text {
                id: locationText

                anchors.fill: parent
                visible: !locationInput.activeFocus
                text: Weather.locationName || Settings.weather.location
                color: Aero.textMuted
                font.pixelSize: 12
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight

                HoverHandler {
                    cursorShape: Qt.IBeamCursor
                }

                TapHandler {
                    onTapped: {
                        locationInput.text = Settings.weather.location;
                        locationInput.forceActiveFocus();
                        locationInput.selectAll();
                    }
                }

            }

            TextInput {
                id: locationInput

                // Enter with nothing highlighted means "use exactly what I
                // typed"; losing focus any other way only refetches if the
                // value actually changed.
                function save(forceRefresh) {
                    const value = text.trim();
                    const changed = value.length > 0 && value !== Settings.weather.location;
                    if (changed)
                        Weather.setPlaceByName(value);
                    else if (forceRefresh)
                        Weather.refresh();

                    Geocode.clear();
                    suggestions.highlighted = -1;
                    focus = false;
                }

                function pick(entry) {
                    locationField.picking = true;
                    // Name and country only. The region is in the list to
                    // tell two same-named places apart while choosing; once
                    // chosen it's just a long string in a 200px field.
                    Weather.setPlace(entry.country ? entry.label + ", " + entry.country : entry.label, entry.latitude, entry.longitude);
                    Geocode.clear();
                    suggestions.highlighted = -1;
                    text = Settings.weather.location;
                    focus = false;
                    locationField.picking = false;
                }

                anchors.fill: parent
                visible: activeFocus
                text: Settings.weather.location
                color: Aero.textBright
                font.pixelSize: 12
                horizontalAlignment: TextInput.AlignRight
                clip: true

                onTextChanged: if (activeFocus)
                    Geocode.query = text

                onActiveFocusChanged: {
                    if (activeFocus) {
                        Geocode.query = text;
                        return;
                    }
                    if (!locationField.picking)
                        save(false);
                }

                Keys.onDownPressed: if (suggestions.count > 0)
                    suggestions.highlighted = (suggestions.highlighted + 1) % suggestions.count
                Keys.onUpPressed: if (suggestions.count > 0)
                    suggestions.highlighted = (suggestions.highlighted - 1 + suggestions.count) % suggestions.count

                Keys.onReturnPressed: suggestions.accept()
                Keys.onEnterPressed: suggestions.accept()

                Keys.onEscapePressed: {
                    // First escape drops the suggestion list, second one
                    // gives up on editing — same two-step the wallpaper
                    // search field uses.
                    if (suggestions.count > 0) {
                        Geocode.clear();
                        suggestions.highlighted = -1;
                        return;
                    }
                    text = Settings.weather.location;
                    focus = false;
                }
            }

        }

        // Refresh, right under the location field. It used to be its own
        // card at the bottom of the tab next to a "last updated at HH:MM"
        // line — a fifth of the tab's width spent on a timestamp nobody
        // reads, since the poll timer keeps this current on its own. The
        // button belongs next to the thing you'd want to re-fetch after
        // editing: the location.
        Item {
            id: refreshRow

            anchors.top: locationField.bottom
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.topMargin: 4
            width: 26
            height: 26

            Gloss {
                anchors.fill: parent
                radius: width / 2
                color: refreshArea.containsMouse ? Colors.md3.surface_container_highest : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: 150
                    }
                }
            }

            Icon {
                id: refreshIcon

                anchors.centerIn: parent
                name: "common/refresh"
                size: 18
                color: Colors.md3.primary

                RotationAnimator {
                    target: refreshIcon
                    from: 0
                    to: -360
                    duration: 1000
                    loops: Animation.Infinite
                    running: Weather.loading
                }

                // The animator leaves rotation wherever it stopped; without
                // this the glyph stays parked at a random angle.
                Connections {
                    target: Weather

                    function onLoadingChanged() {
                        if (!Weather.loading)
                            refreshIcon.rotation = 0;
                    }
                }
            }

            MouseArea {
                id: refreshArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Weather.loading ? Qt.ArrowCursor : Qt.PointingHandCursor
                onClicked: if (!Weather.loading)
                    Weather.refresh()
            }
        }

        Row {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 14
            spacing: 14

            Row {
                spacing: 5

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "weather/thermometer"
                    size: 14
                    color: "#ea999c"
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.fmt(root.current.feelsLikeC, "°")
                    color: Aero.textMuted
                    font.pixelSize: 12
                }

            }

            Row {
                spacing: 5

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "weather/humidity"
                    size: 14
                    color: "#85c1dc"
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.fmt(root.current.humidity, "%")
                    color: Aero.textMuted
                    font.pixelSize: 12
                }

            }

            Row {
                spacing: 5

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "weather/wind"
                    size: 14
                    color: "#a6d189"
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.fmt(root.current.windSpeedKmph, " km/h") + " " + root.windArrow(root.windDir8(root.current.windDir))
                    color: Aero.textMuted
                    font.pixelSize: 12
                }

            }

        }

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Aero.glassTop
            }

            GradientStop {
                position: 0.55
                color: Qt.darker(Aero.glassTop, 1.6)
            }

            GradientStop {
                position: 1
                color: Aero.glassBottom
            }

        }

    }

// The suggestion list, OUTSIDE `panel`: that rectangle clips, because
// cropping the condition artwork is its job, and a list anchored under
// the field was cut off at the card's bottom edge. `panel` fills this
// item, so the field's y is the same number in both — the list can be
// placed in this coordinate space without mapping.
//
// Wider than the field, because "Región Metropolitana, Chile" is the
// part that tells two Santiagos apart.
    Gloss {
        id: suggestions

        readonly property var model: Geocode.results
        readonly property int count: model.length
        property int highlighted: -1

        function accept() {
            if (highlighted >= 0 && highlighted < count)
                locationInput.pick(model[highlighted]);
            else
                locationInput.save(true);
        }

        // Resetting the highlight on every new set of results stops
        // enter from picking whatever happened to be at that index for
        // the previous query.
        onModelChanged: highlighted = -1

        y: locationField.y + locationField.height + 4
        anchors.right: parent.right
        anchors.rightMargin: 14
        width: Math.min(parent.width - 28, 300)
        height: column.implicitHeight + 8
        visible: locationInput.activeFocus && suggestions.count > 0
        z: 2

        radius: 8
        color: Colors.md3.surface_container_high
        border.color: Aero.glassRim
        border.width: 1

        Column {
            id: column

            anchors.fill: parent
            anchors.margins: 4

            Repeater {
                model: suggestions.model

                delegate: Gloss {
                    required property var modelData
                    required property int index

                    width: column.width
                    height: 34
                    radius: 6
                    color: index === suggestions.highlighted || rowArea.containsMouse ? Colors.md3.surface_container_highest : "transparent"

                    Column {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0

                        Text {
                            width: parent.width
                            text: modelData.label
                            color: Aero.textBright
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: modelData.detail
                            color: Aero.textMuted
                            font.pixelSize: 10
                            elide: Text.ElideRight
                            visible: text.length > 0
                        }

                    }

                    MouseArea {
                        id: rowArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: suggestions.highlighted = index
                        onClicked: locationInput.pick(modelData)
                    }

                }

            }

        }

    }
}
