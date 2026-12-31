import QtQuick
import Quickshell

import qs.config
import qs.services
import qs.widgets
import "chile.js" as Chile

// The calendar on every Chilean kitchen wall: big condensed numbers, Sundays
// and holidays in red, the saint of the day underneath, the moon in the empty
// squares and the months either side in the corners. Drawn rather than
// scanned, so it works for any month; chile.js has what it says. Always in
// Spanish, like the original.
Item {
    id: root

    required property int month
    required property int year

    signal previous
    signal next
    signal titleClicked

    readonly property color ink: "#1f2240"
    readonly property color red: "#d9272e"
    readonly property color line: "#565a78"
    readonly property color pen: "#c02a45b8"

    readonly property var holidays: Chile.holidays(root.year)
    readonly property var weeks: Chile.weeks(root.year, root.month)
    readonly property var moons: Chile.moons(root.year, root.month)
    readonly property int lead: root.weeks[0].filter(d => d === 0).length

    readonly property real pad: Math.round(root.width * 0.022)
    readonly property real headHeight: Math.round(root.height * 0.2)

    // The names get small; pointing at a day spells them out.
    property Item pointed: root
    property bool hovered: false

    Tooltip {
        target: root.pointed
        text: {
            const c = root.pointed;
            return c === root ? "" : c.holiday !== "" && c.holiday !== c.saint ? c.holiday + " · " + c.saint : c.saint;
        }
    }

    FontLoader {
        id: numbers
        source: "file://" + Quickshell.shellDir + "/assets/fonts/Anton.ttf"
    }
    FontLoader {
        id: wide
        source: "file://" + Quickshell.shellDir + "/assets/fonts/ArchivoBlack.ttf"
    }
    FontLoader {
        id: narrow
        source: "file://" + Quickshell.shellDir + "/assets/fonts/ArchivoNarrow.ttf"
    }

    // Shrinks to its box, so everything scales with the module.
    component Print: Text {
        color: root.ink
        fontSizeMode: Text.Fit
        minimumPixelSize: 4
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // The months still to come, under this one.
    Repeater {
        model: 3

        Rectangle {
            required property int index

            x: 2 - index
            y: 4 - index * 2
            width: root.width - 4 + index
            height: root.height - 4
            radius: 2
            color: "#dcd8cd"
            border.width: 1
            border.color: "#40000000"
        }
    }

    Rectangle {
        id: paper

        width: root.width - 1
        height: root.height - 5
        radius: 2
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#e4e1d8"
            }
            GradientStop {
                position: 0.05
                color: "#fdfcf8"
            }
            GradientStop {
                position: 1
                color: "#f3f1ea"
            }
        }

        // Staples.
        Repeater {
            model: [0.3, 0.7]

            Rectangle {
                required property real modelData

                x: paper.width * modelData - width / 2
                y: 3
                width: Math.max(14, paper.width * 0.04)
                height: 2
                radius: 1
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "#c9c9ce"
                    }
                    GradientStop {
                        position: 1
                        color: "#55555c"
                    }
                }
            }
        }
    }

    Mini {
        id: before

        x: root.pad
        offset: -1
        onClicked: root.previous()
    }

    Mini {
        id: after

        x: root.width - width - root.pad
        offset: 1
        onClicked: root.next()
    }

    Item {
        id: title

        anchors.left: before.right
        anchors.right: after.left
        anchors.margins: root.pad * 0.6
        y: root.pad
        height: root.headHeight - root.pad * 0.5

        Print {
            y: -parent.height * 0.06
            width: parent.width
            height: parent.height * 0.68
            text: Chile.MONTHS[root.month].toUpperCase()
            font.family: wide.name
            font.pixelSize: 200
        }

        Print {
            y: parent.height * 0.46
            width: parent.width
            height: parent.height * 0.62
            text: root.year
            color: root.red
            font.family: wide.name
            font.pixelSize: 200
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.titleClicked()
        }
    }

    Rectangle {
        id: bar

        x: root.pad
        y: root.pad + root.headHeight
        width: root.width - root.pad * 2
        height: Math.round(root.height * 0.07)
        color: root.ink
        topLeftRadius: 5
        topRightRadius: 5

        Repeater {
            model: Chile.DAYS

            Item {
                id: weekday

                required property string modelData
                required property int index

                x: bar.width / 7 * index
                width: bar.width / 7
                height: bar.height

                Print {
                    anchors.fill: parent
                    anchors.margins: parent.height * 0.14
                    text: weekday.modelData.toUpperCase()
                    color: "#fdfcf8"
                    font.family: narrow.name
                    font.weight: Font.Bold
                    font.pixelSize: 60
                }

                Rectangle {
                    visible: weekday.index > 0
                    width: 1
                    height: parent.height
                    color: "#f3f1ea"
                }
            }
        }
    }

    Rectangle {
        id: grid

        readonly property real cellWidth: width / 7
        readonly property real cellHeight: height / root.weeks.length

        x: root.pad
        y: bar.y + bar.height + Math.round(root.pad * 0.4)
        width: bar.width
        height: root.height - y - root.pad - 5
        color: "transparent"
        border.width: 1
        border.color: root.line
        bottomLeftRadius: 5
        bottomRightRadius: 5

        Repeater {
            model: 6

            Rectangle {
                required property int index

                x: Math.round(grid.cellWidth * (index + 1))
                width: 1
                height: grid.height
                color: root.line
            }
        }

        Repeater {
            model: root.weeks.length - 1

            Rectangle {
                required property int index

                y: Math.round(grid.cellHeight * (index + 1))
                width: grid.width
                height: 1
                color: root.line
            }
        }

        Repeater {
            model: root.weeks.length * 7

            Item {
                id: cell

                required property int index

                readonly property int day: root.weeks[Math.floor(index / 7)]?.[index % 7] ?? 0
                readonly property string holiday: root.holidays[root.month + "-" + day] ?? ""
                readonly property string saint: day > 0 ? Chile.saint(root.month, day) : ""
                readonly property bool today: day > 0 && day === Time.dateTime.getDate() && root.month === Time.dateTime.getMonth() && root.year === Time.dateTime.getFullYear()
                // Which empty square this is, counting from the first.
                readonly property var moon: day > 0 ? null : root.moons[index < 7 ? index : root.lead + index % 7 - root.weeks[root.weeks.length - 1].indexOf(0)] ?? null

                x: grid.cellWidth * (index % 7)
                y: grid.cellHeight * Math.floor(index / 7)
                width: grid.cellWidth
                height: grid.cellHeight

                Print {
                    visible: cell.day > 0
                    x: parent.width * 0.06
                    // Taller than its share: the font leaves a lot of air
                    // above and below the digits.
                    y: -parent.height * 0.12
                    width: parent.width * 0.88
                    height: parent.height * 1.03
                    text: cell.day
                    color: cell.holiday !== "" || cell.index % 7 === 6 ? root.red : root.ink
                    font.family: numbers.name
                    font.pixelSize: 200
                }

                Print {
                    visible: cell.day > 0
                    x: 2
                    y: parent.height * 0.77
                    width: parent.width - 4
                    height: parent.height * 0.2
                    text: cell.holiday || cell.saint
                    color: cell.holiday !== "" ? root.red : root.ink
                    font.family: narrow.name
                    font.weight: Font.DemiBold
                    font.pixelSize: Math.max(5, cell.height * 0.15)
                    elide: Text.ElideRight
                }

                Loader {
                    anchors.fill: parent
                    active: cell.moon !== null
                    sourceComponent: Moon {
                        phase: cell.moon.phase
                        days: cell.moon.days
                    }
                }

                // Ringed in biro, as one does.
                Canvas {
                    anchors.fill: parent
                    visible: cell.today
                    onVisibleChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const c = getContext("2d"), w = width, h = height;
                        c.reset();
                        if (!cell.today)
                            return;
                        c.strokeStyle = root.pen;
                        c.lineWidth = Math.max(1.2, w * 0.022);
                        c.lineCap = "round";
                        c.beginPath();
                        for (let i = 0; i <= 90; i++) {
                            const t = i / 90 * 4.35 * Math.PI - 2.2, wob = 1 + 0.045 * Math.sin(t * 0.7 + 1) - i * 0.0006;
                            c.lineTo(w * 0.5 + w * 0.43 * wob * Math.cos(t), h * 0.42 + h * 0.37 * wob * Math.sin(t + 0.12));
                        }
                        c.stroke();
                    }
                }

                property bool hovered: false

                HoverHandler {
                    id: hover
                    enabled: cell.day > 0
                    // In this order: the tooltip only hears a change on the
                    // item it's already watching.
                    onHoveredChanged: {
                        if (hovered)
                            root.pointed = cell;
                        cell.hovered = hovered;
                    }
                }
            }
        }
    }

    component Moon: Item {
        id: moon

        required property int phase
        required property var days

        Print {
            y: parent.height * 0.05
            width: parent.width
            height: parent.height * 0.2
            text: "DÍA " + moon.days.map(d => String(d).padStart(2, "0")).join("/")
            font.family: narrow.name
            font.pixelSize: Math.max(5, moon.height * 0.15)
        }

        Canvas {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.46
            height: width
            onWidthChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), r = width / 2 - 1;
                c.reset();
                c.translate(width / 2, height / 2);
                c.fillStyle = c.strokeStyle = "#6d6f7c";
                c.beginPath();
                if (moon.phase % 2 === 0) {
                    c.arc(0, 0, r, 0, 2 * Math.PI);
                    moon.phase === 0 ? c.stroke() : c.fill();
                    return;
                }
                if (moon.phase === 3)
                    c.scale(-1, 1);
                c.arc(-r * 0.4, 0, r, -Math.PI / 2, Math.PI / 2);
                c.bezierCurveTo(r * 0.25, r * 0.6, r * 0.25, -r * 0.6, -r * 0.4, -r);
                c.fill();
            }
        }

        Print {
            y: parent.height * 0.76
            width: parent.width
            height: parent.height * 0.2
            text: ["NUEVA", "CRECIENTE", "LLENA", "MENGUANTE"][moon.phase]
            font.family: narrow.name
            font.pixelSize: Math.max(5, moon.height * 0.15)
        }
    }

    // Last month or next, and the way to get there.
    component Mini: Item {
        id: mini

        required property int offset
        signal clicked

        readonly property date first: new Date(root.year, root.month + offset, 1)
        readonly property var feasts: Chile.holidays(first.getFullYear())
        readonly property var weeks: Chile.weeks(first.getFullYear(), first.getMonth())
        readonly property real rowHeight: (height - heading.height - 4) / (weeks.length + 1)

        y: root.pad * 1.1
        width: root.width * 0.22
        height: root.headHeight - root.pad * 0.6

        Item {
            id: heading

            width: parent.width
            height: parent.height * 0.15

            Print {
                height: parent.height
                width: parent.width * 0.7
                horizontalAlignment: Text.AlignLeft
                text: Chile.MONTHS[mini.first.getMonth()].toUpperCase()
                color: root.red
                font.family: wide.name
                font.pixelSize: 40
            }

            Print {
                anchors.right: parent.right
                height: parent.height
                width: parent.width * 0.3
                horizontalAlignment: Text.AlignRight
                text: mini.first.getFullYear()
                color: root.red
                font.family: wide.name
                font.pixelSize: 40
            }
        }

        Rectangle {
            y: heading.height + 1
            width: parent.width
            height: parent.height - y
            radius: 3
            color: miniHover.hovered ? "#28d9272e" : "transparent"
            border.width: 1
            border.color: root.ink

            Rectangle {
                width: parent.width
                height: mini.rowHeight
                topLeftRadius: 3
                topRightRadius: 3
                color: root.ink
            }
        }

        Repeater {
            model: (mini.weeks.length + 1) * 7

            Print {
                required property int index

                readonly property int day: index < 7 ? 0 : mini.weeks[Math.floor(index / 7) - 1]?.[index % 7] ?? 0
                readonly property bool feast: index % 7 === 6 || mini.feasts[mini.first.getMonth() + "-" + day] !== undefined

                x: mini.width / 7 * (index % 7)
                y: heading.height + 1 + mini.rowHeight * Math.floor(index / 7)
                width: mini.width / 7
                height: mini.rowHeight
                text: index < 7 ? Chile.DAYS[index][0] : day || ""
                color: index < 7 ? "#fdfcf8" : feast ? root.red : root.ink
                font.family: narrow.name
                font.weight: Font.Bold
                font.pixelSize: 40
            }
        }

        HoverHandler {
            id: miniHover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            onClicked: mini.clicked()
        }
    }
}
