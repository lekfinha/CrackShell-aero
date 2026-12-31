// Big section (right side) of the Time tab — a month calendar.

import QtQuick
import Quickshell
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

// As of Qt 6.6, MonthGrid/DayOfWeekRow/Calendar graduated out of the old
// Qt.labs.calendar incubation module straight into QtQuick.Controls, so
// there's no hand-rolled grid math needed here — just a custom delegate to
// match the shell's own color scheme instead of the default Controls style.
Item {
    // ---- Month/year picker popup -----------------------------------------

    id: root

    // Bound reactively to the real current month/year until the user
    // navigates away — the first manual assignment converts this from a
    // live binding into a static value (same one-way-binding behavior
    // noted elsewhere in this project, e.g. DismissablePopup's `open`),
    // which is exactly what's wanted here: it tracks "now" until you
    // deliberately look at a different month.
    readonly property string assets: "file://" + Quickshell.shellDir + "/assets/icons/calendar/"

    // Width of the week number column, shared by the grid and by the
    // spacer that keeps the weekday header aligned over it.
    readonly property int weekColumnWidth: 26
    readonly property bool chilean: Skins.calendarPanel === "chileno"
    property int displayMonth: Time.dateTime.getMonth()
    property int displayYear: Time.dateTime.getFullYear()

    // Pure data mutation, no animation/side effects — callers wrap these
    // (or an equivalent inline function) with gridContainer.animatedNavigate
    // for the slide transition.
    function goToPreviousMonth() {
        if (displayMonth === 0) {
            displayMonth = 11;
            displayYear -= 1;
        } else {
            displayMonth -= 1;
        }
    }

    function goToNextMonth() {
        if (displayMonth === 11) {
            displayMonth = 0;
            displayYear += 1;
        } else {
            displayMonth += 1;
        }
    }

    // The panel art, rather than a generic glass pane — this is the one
    // surface in the shell that should look like a printed calendar backing.
    //
    // It's a near-opaque bitmap (94% mean alpha), so no glass setting could
    // ever see through it; fading the whole image is what lets the backdrop
    // in. A texture needs more alpha than a flat fill to still read as a
    // texture, hence the bump over a plain card.
    Image {
        anchors.fill: parent
        source: root.chilean || Skins.calendarPanel === "plain" ? "" : Skins.calendarPanelSource
        // Stretch, not PreserveAspectFit: the skins aren't the same shape
        // (375x280 against zcalendar's 450x281), and fitting would letterbox
        // the grid's background instead of filling the card.
        fillMode: Image.Stretch
        sourceSize.width: 750
        smooth: true
        asynchronous: true
        opacity: Math.min(1, Aero.cardOpacity * 2.5)
    }

    // Cycles the backdrop, the same click the clock and the cards take. It's
    // declared here, before the grid, so it sits underneath it: a click on a
    // day or an arrow is theirs, and only clicks that reach the backing
    // change the skin.
    MouseArea {
        anchors.fill: parent
        onClicked: Skins.cycle("calendarPanel")
    }

    Loader {
        anchors.fill: parent
        active: root.chilean
        sourceComponent: ChileCalendar {
            month: root.displayMonth
            year: root.displayYear
            onPrevious: root.goToPreviousMonth()
            onNext: root.goToNextMonth()
            onTitleClicked: monthYearPicker.open()
        }
    }

    Popup {
        id: monthYearPicker

        // Year being browsed within the popup — independent from
        // root.displayYear until a month is actually picked, so browsing
        // years in the popup doesn't affect the calendar behind it.
        property int pickerYear: root.displayYear

        parent: root
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onOpened: pickerYear = root.displayYear

        background: Rectangle {
            radius: 12
            color: Colors.md3.surface_container_high
            border.color: Colors.md3.outline_variant
        }

        contentItem: ColumnLayout {
            spacing: 12

            RowLayout {
                Layout.fillWidth: true

                ArrowButton {
                    direction: "left"
                    onClicked: monthYearPicker.pickerYear -= 1
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: monthYearPicker.pickerYear
                    color: Colors.md3.on_surface
                    font.pixelSize: 16
                    font.bold: true
                }

                ArrowButton {
                    direction: "right"
                    onClicked: monthYearPicker.pickerYear += 1
                }

            }

            GridLayout {
                columns: 3
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: 12

                    delegate: Gloss {
                        id: monthCell

                        required property int index
                        readonly property bool isSelected: index === root.displayMonth && monthYearPicker.pickerYear === root.displayYear

                        implicitWidth: 64
                        implicitHeight: 36
                        radius: 8
                        color: isSelected ? Colors.md3.primary : (monthCellMouse.containsMouse ? Colors.md3.surface_container_highest : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: Strings.locale.standaloneMonthName(monthCell.index, Locale.ShortFormat)
                            color: monthCell.isSelected ? Colors.md3.on_primary : Colors.md3.on_surface
                        }

                        MouseArea {
                            id: monthCellMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const targetMonth = monthCell.index;
                                const targetYear = monthYearPicker.pickerYear;
                                const currentTotal = root.displayYear * 12 + root.displayMonth;
                                const targetTotal = targetYear * 12 + targetMonth;
                                const direction = targetTotal === currentTotal ? 0 : (targetTotal > currentTotal ? 1 : -1);
                                monthYearPicker.close();
                                if (direction === 0)
                                    return ;
 // already viewing this month
                                gridContainer.animatedNavigate(direction, function() {
                                    root.displayMonth = targetMonth;
                                    root.displayYear = targetYear;
                                });
                            }
                        }

                    }

                }

            }

        }

    }

    ColumnLayout {
        // ---- Header: prev arrow / month-year title / next arrow ---------
        // The title is flanked by two Layout.fillWidth spacers rather than
        // filling the row itself, so it only takes the width its own text
        // actually needs while staying centered between the two arrows.
        // ---- Weekday header ------------------------------------------------
        // ---- Month grid, with slide transition on navigation --------------

        visible: !root.chilean
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ArrowButton {
                direction: "left"
                onClicked: gridContainer.animatedNavigate(-1, root.goToPreviousMonth)
            }

            Item {
                Layout.fillWidth: true
            }

            Item {
                id: titlePill

                implicitWidth: titleText.implicitWidth + 24
                implicitHeight: titleText.implicitHeight + 10

                Gloss {
                    anchors.fill: parent
                    radius: height / 2
                    color: titleMouse.containsMouse ? Colors.md3.surface_container_highest : "transparent"
                }

                Text {
                    id: titleText

                    anchors.centerIn: parent
                    text: Strings.locale.monthName(root.displayMonth) + " " + root.displayYear
                    color: Colors.md3.on_surface
                    font.pixelSize: 18
                    font.bold: true
                }

                MouseArea {
                    id: titleMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: monthYearPicker.open()
                }

            }

            Item {
                Layout.fillWidth: true
            }

            ArrowButton {
                direction: "right"
                onClicked: gridContainer.animatedNavigate(1, root.goToNextMonth)
            }

        }

        // The header sits in a row with a spacer the exact width of the week
        // number column, so the weekday names stay over their own columns
        // once that column is in front of the grid.
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            Item {
                Layout.preferredWidth: root.weekColumnWidth
            }

            DayOfWeekRow {
                id: dayOfWeekRow

                Layout.fillWidth: true
                locale: monthGrid.locale

                delegate: Text {
                    required property string shortName

                    text: shortName
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: Colors.md3.on_surface_variant
                    font.pixelSize: 12
                }

            }

        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // The gadget's own calendar carries these, and they're the one
            // thing it had that this grid didn't. Qt pairs WeekNumberColumn
            // with MonthGrid for exactly this, so the numbering follows the
            // locale's week rules rather than being computed here.
            WeekNumberColumn {
                Layout.preferredWidth: root.weekColumnWidth
                Layout.fillHeight: true
                month: root.displayMonth
                year: root.displayYear
                locale: monthGrid.locale

                delegate: Text {
                    required property int weekNumber

                    text: weekNumber
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: Colors.md3.on_surface_variant
                    opacity: 0.55
                    font.pixelSize: 11
                }

            }

            Item {
                // MonthGrid has no "old"/"new" state of its own to animate
                // between — it just redraws instantly when month/year change.
                // So the outgoing frame is captured as a still image (ghost)
                // right before the change, the real grid is updated and parked
                // off-screen on the incoming side, then both are animated
                // simultaneously: ghost slides out, the real grid slides in.

                id: gridContainer

                property bool transitioning: false

                // direction: -1 = previous (content slides right), 1 = next
                // (content slides left). changeFn actually mutates
                // root.displayMonth/displayYear. Used by both the header arrows
                // and the picker popup's month selection.
                function animatedNavigate(direction, changeFn) {
                    if (transitioning)
                        return ;

                    // The Chilean one has its own sheet over this grid, and a
                    // hidden item can't be grabbed.
                    if (root.chilean) {
                        changeFn();
                        return ;
                    }

                    transitioning = true;
                    monthGrid.grabToImage(function(result) {
                        ghost.source = result.url;
                        ghost.x = 0;
                        ghost.visible = true;
                        changeFn(); // monthGrid redraws now, hidden behind ghost
                        monthGrid.x = direction * gridContainer.width;
                        ghostSlideAnim.from = 0;
                        ghostSlideAnim.to = -direction * gridContainer.width;
                        ghostSlideAnim.restart();
                        gridSlideAnim.from = direction * gridContainer.width;
                        gridSlideAnim.to = 0;
                        gridSlideAnim.restart();
                    });
                }

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                MonthGrid {
                    id: monthGrid

                    width: parent.width
                    height: parent.height
                    month: root.displayMonth
                    year: root.displayYear
                    locale: Strings.locale

                    delegate: Item {
                        id: dayDelegate

                        required property var model

                        opacity: dayDelegate.model.month === monthGrid.month ? 1 : 0.35

                        Gloss {
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            radius: width / 2
                            color: dayDelegate.model.today ? Colors.md3.primary : "transparent"
                        }

                        Text {
                            anchors.centerIn: parent
                            text: dayDelegate.model.day
                            color: dayDelegate.model.today ? Colors.md3.on_primary : Colors.md3.on_surface
                            font.pixelSize: 13
                        }

                    }

                }

                Image {
                    id: ghost

                    width: gridContainer.width
                    height: gridContainer.height
                    visible: false
                    cache: false
                    asynchronous: false
                }

                NumberAnimation {
                    id: ghostSlideAnim

                    target: ghost
                    property: "x"
                    duration: 220
                    easing.type: Easing.OutCubic
                    onStopped: {
                        ghost.visible = false;
                        gridContainer.transitioning = false;
                    }
                }

                NumberAnimation {
                    id: gridSlideAnim

                    target: monthGrid
                    property: "x"
                    duration: 220
                    easing.type: Easing.OutCubic
                }

            }

        }

    }

    // Small circular hover button used for month/year navigation, both in
    // the header and inside the picker popup — background tints on hover
    // rather than the glyph itself, and the hit target is the full circle
    // rather than just the glyph's tight text bounds.
    component ArrowButton: Item {
        id: arrowButton

        // "left" or "right" — the gadget ships a separate bitmap per
        // direction and per state, so this picks a file rather than
        // mirroring or tinting one.
        property string direction: "left"

        signal clicked()

        implicitWidth: 26
        implicitHeight: 26

        Image {
            anchors.centerIn: parent
            width: 21
            height: 21
            smooth: true
            asynchronous: true
            source: !Skins.has("calendar") ? "" : root.assets + "arrow-" + arrowButton.direction + (arrowMouse.pressed ? "-press" : arrowMouse.containsMouse ? "-over" : "") + ".png"
        }

        Text {
            anchors.centerIn: parent
            visible: !Skins.has("calendar")
            text: arrowButton.direction === "left" ? "‹" : "›"
            color: arrowMouse.containsMouse ? Colors.md3.primary : Colors.md3.on_surface
            font.pixelSize: 22
        }

        MouseArea {
            id: arrowMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: arrowButton.clicked()
        }

    }

}
