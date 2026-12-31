import QtQuick
import "weather"

// Weather tab layout: split top/bottom via `proportion`. The top section is
// itself split left/right via `topSectionProportion` — only the left part
// (current conditions) is built so far; the rest are placeholders until
// their content is decided.
Item {
    id: root

    // Instantiated via Loader's sourceComponent from InfoPanel — this fills
    // whatever size the Loader (and in turn the fixed content area) gives it.
    anchors.fill: parent

    readonly property int sectionSpacing: 8
    // Height available for the 2 stacked sections (top / bottom) once the
    // 1 gap between them is accounted for.
    readonly property real usableHeight: height - sectionSpacing
    // Height fraction taken by the top section. Taller than an even split
    // because the current-conditions box is aspect-locked to its artwork
    // (see artAspect) and a short box would leave most of each illustration
    // cropped away.
    readonly property real proportion: 0.58

    // The condition artwork ships on a 230x154 canvas, so the box that hosts
    // it gets that same ratio — a mismatched box leaves dead glass along one
    // edge. (The source gadget frames are 264x194, but those carry a
    // transparent margin that read as a gap once scaled; the art here is
    // cropped to its content.)
    readonly property real artAspect: 230 / 154

    Column {
        anchors.fill: parent
        spacing: root.sectionSpacing

        Row {
            id: topSection

            width: parent.width
            height: root.usableHeight * root.proportion
            spacing: root.sectionSpacing

            // Over the hourly strip while the place search is open: its
            // suggestion list is taller than this row and would otherwise
            // disappear behind the card below, which paints later.
            z: currentWeather.searching ? 2 : 0

            readonly property real usableWidth: width - root.sectionSpacing

            CurrentWeatherSection {
                id: currentWeather

                // Same reason, one level down: the list overflows this card
                // and DailyForecast is its later-painted sibling.
                z: searching ? 2 : 0

                // Driven by height, not by a width fraction, so the box
                // always matches the artwork's own proportions. Capped so a
                // very tall tab can't squeeze the forecast beside it.
                width: Math.min(parent.height * root.artAspect, topSection.usableWidth * 0.6)
                height: parent.height
            }

            DailyForecast {
                width: topSection.usableWidth - currentWeather.width
                height: parent.height
            }
        }

        HourlyForecast {
            width: parent.width
            height: root.usableHeight * (1 - root.proportion)
        }
    }
}
