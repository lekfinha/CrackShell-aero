import QtQuick

import qs.config
import qs.services

// Countdown
// ---------
// Days until a date, on the tear-off pad from the Win7 "Countdown 2 Date"
// gadget: a coloured header carrying the label, the number large in the
// middle, and the unit under it. Eight colours ship as eight sheets; click
// to cycle them.
//
// Label and target live in config.json (`countdown`), since the whole point
// is that it counts to something you chose.
Item {
    id: root

    property string label: Settings.countdown.label
    // ISO yyyy-MM-dd.
    property string target: Settings.countdown.target

    readonly property real aspect: 130 / 150

    implicitWidth: 130
    implicitHeight: 150

    // Whole days between today and the target, both taken as local midnight.
    //
    // Normalised through Date.UTC rather than subtracting the two dates
    // directly: a plain subtraction spans any DST change between here and
    // the target, so a date 10 days out comes back as 9.96 or 10.04 days and
    // truncates to the wrong number roughly twice a year.
    readonly property int daysLeft: {
        const parts = root.target.split("-");
        if (parts.length !== 3)
            return 0;

        const now = Time.dateTime;
        const today = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
        const then = Date.UTC(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));

        return Math.round((then - today) / 86400000);
    }

    readonly property int magnitude: Math.abs(daysLeft)

    readonly property string unit: {
        if (daysLeft === 0)
            return Strings.tr("countdown.today");
        if (daysLeft < 0)
            return Strings.tr(magnitude === 1 ? "countdown.dayAgo" : "countdown.daysAgo");
        return Strings.tr(magnitude === 1 ? "countdown.day" : "countdown.days");
    }

    // Same shadowless black the gadget printed on its sheet — the page is
    // always light, so this one doesn't need DateCard's halo.
    component SheetText: Text {
        color: "#1a1a1a"
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
    }

    Item {
        id: sheet

        anchors.centerIn: parent
        height: Math.min(parent.height, parent.width / root.aspect)
        width: height * root.aspect

        // A sheet off a desk calendar, when there is no art for one.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 6
            visible: !Skins.has("countdown")
            radius: 6
            border.width: 1
            border.color: "#50000000"
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#ffffff"
                }
                GradientStop {
                    position: 1
                    color: "#dfe5ea"
                }
            }

            Gloss {
                width: parent.width
                height: parent.height * 0.2
                topLeftRadius: 6
                topRightRadius: 6
                color: Colors.md3.primary_container
            }
        }

        Image {
            anchors.fill: parent
            source: Skins.has("countdown") ? Skins.countdownSheetSource : ""
            sourceSize.width: 400
            smooth: true
            asynchronous: true
        }

        // Offsets below are fractions of the sheet's 130x150 art, measured
        // off the gadget's own icon. The page's printable area stops well
        // short of the edges, hence the margins.
        SheetText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.27
            width: parent.width * 0.82
            elide: Text.ElideRight
            text: root.label
            font.pixelSize: parent.height * 0.1
        }

        SheetText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.42
            text: root.magnitude
            font.pixelSize: parent.height * 0.36
        }

        SheetText {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.81
            width: parent.width * 0.82
            elide: Text.ElideRight
            text: root.unit
            font.pixelSize: parent.height * 0.087
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Skins.cycle("countdownSheet")
        }
    }
}
