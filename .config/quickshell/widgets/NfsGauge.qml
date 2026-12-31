import QtQuick
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects

import qs.config
import qs.services
import qs.widgets

// NfsGauge
// --------
// The Need for Speed: Most Wanted dashboard, reading this machine instead of
// a car:
//
//   tachometer      CPU load, with the same figure in the centre readout
//   turbo (- / +)   memory in use
//   outer left arc  temperature  (the game's speedbreaker clock)
//   outer right arc battery      (the game's nitrous)
//
// Every piece of the mod's art is white on transparent, because the game
// tints it at runtime — so colour here comes from the generated theme and
// nothing is baked in. ColorOverlay replaces the RGB and keeps the alpha,
// which is exactly what a white mask wants; a plain tint would wash the
// shape out instead of recolouring it.
//
// The art is laid out in the mod's own 512x512 frame and everything below
// is a fraction of that, so the whole gauge scales as one piece. The needles
// are 128x512 strips that pivot on their own centre, which is the frame's
// centre — the same contract the analog clock hands use.
Item {
    id: root

    // 0..100, all of them.
    property real tachValue: SystemStats.cpuUsage
    property real turboValue: SystemStats.memoryUsage
    property real tempValue: Math.min(100, SystemStats.temperature)
    property real batteryValue: Battery.percentage

    // Which redline the dial is printed with. Cosmetic: the needle sweeps
    // the same arc either way, only the numbers around it change.
    property string redline: "10000"

    readonly property string dir: Skins.nfsGaugeDir

    readonly property color dialColor: Colors.md3.primary
    readonly property color plateColor: Colors.md3.surface_container_highest
    readonly property color needleColor: Colors.md3.error
    readonly property color tempColor: Colors.md3.tertiary
    readonly property color batteryColor: Colors.md3.secondary

    implicitWidth: 240
    implicitHeight: 240

    // The tachometer's zero sits at roughly eight o'clock and its top of
    // scale at four, sweeping the long way over the top: 240 degrees
    // starting 60 clockwise of straight down, which is where the needle art
    // points before it's turned.
    readonly property real tachStart: 60
    readonly property real tachSweep: 240

    // The boost arc is the shallow one across the bottom. Its ends sit about
    // fifty degrees either side of down, measured off the art's own width.
    readonly property real turboStart: -50
    readonly property real turboSweep: 100

    // A white mask drawn in a colour. The source has to stay in the scene
    // for the effect to have something to render, it just isn't drawn
    // itself.
    component Mask: Item {
        id: mask

        required property string piece
        required property color tint
        // The digits are shared by every skin, so they don't live under
        // one; everything else does.
        property string base: root.dir

        Image {
            id: src
            anchors.fill: parent
            source: mask.base + mask.piece + ".png"
            sourceSize.width: 512
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: true
            visible: false
        }

        ColorOverlay {
            anchors.fill: parent
            source: src
            color: mask.tint
        }
    }

    Item {
        id: frame

        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width

        // ---- the two outer arcs ------------------------------------------
        //
        // Drawn rather than bitmapped: the mod doesn't ship them, and an arc
        // that has to sweep by value wants to be geometry anyway. Qt's angles
        // run clockwise from three o'clock, with y downward — so 270 is the
        // top of the dial.
        component Arc: Shape {
            id: arc

            required property real startAngle
            required property real spanAngle
            required property real fraction
            required property color tint
            property real radius: 0.47
            property real thickness: 0.035

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            // The unlit track, so the arc reads as a gauge at zero rather
            // than as nothing at all.
            ShapePath {
                strokeColor: Qt.rgba(arc.tint.r, arc.tint.g, arc.tint.b, 0.18)
                strokeWidth: frame.width * arc.thickness
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: frame.width / 2
                    centerY: frame.height / 2
                    radiusX: frame.width * arc.radius
                    radiusY: frame.width * arc.radius
                    startAngle: arc.startAngle
                    sweepAngle: arc.spanAngle
                }
            }

            ShapePath {
                strokeColor: arc.tint
                strokeWidth: frame.width * arc.thickness
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: frame.width / 2
                    centerY: frame.height / 2
                    radiusX: frame.width * arc.radius
                    radiusY: frame.width * arc.radius
                    startAngle: arc.startAngle
                    sweepAngle: arc.spanAngle * Math.max(0, Math.min(1, arc.fraction))
                }
            }
        }

        Arc {
            startAngle: 180
            spanAngle: 115
            fraction: root.tempValue / 100
            tint: root.tempColor
        }

        // One arc per cell when there's more than one, side by side in the
        // same band: battery 1 outside, 2 inside, as the tooltip numbers
        // them.
        Repeater {
            model: Battery.cells.length > 1 ? Battery.cells : [Battery.device]

            Arc {
                required property var modelData
                required property int index
                readonly property int count: Math.max(1, Battery.cells.length)

                startAngle: 305
                spanAngle: 115
                fraction: modelData?.percentage ?? 0
                tint: root.batteryColor
                thickness: count > 1 ? 0.042 / count - 0.005 : 0.035
                radius: 0.47 + (count > 1 ? ((count - 1) / 2 - index) * 0.042 / count : 0)
            }
        }

        // A badge on each arc saying what it measures, the way the game put
        // a clock on the speedbreaker and a bottle on the nitrous. Drawn,
        // not bitmapped: the mod ships neither icon, the game's own are
        // flat single-colour outlines, and drawn ones recolour with the arc
        // for free.
        //
        // Spelled out twice rather than shared as an inline component —
        // QML refused to register one here and the saving was about ten
        // lines, which is less than the argument was worth.

        // Thermometer, on the temperature arc: a tube with a bulb.
        Item {
            // Just past where its arc starts, in the open gap across the
            // bottom, so the badge sits beside the arc instead of on it.
            readonly property real angle: 168 * Math.PI / 180

            width: frame.width * 0.15
            height: width
            x: frame.width / 2 + Math.cos(angle) * frame.width * 0.47 - width / 2
            y: frame.height / 2 + Math.sin(angle) * frame.width * 0.47 - height / 2

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                width: parent.width * 0.3
                height: parent.height * 0.62
                radius: width / 2
                color: "transparent"
                border.color: root.tempColor
                border.width: Math.max(1, parent.width * 0.1)
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: parent.width * 0.48
                height: width
                radius: width / 2
                color: root.tempColor
            }
        }

        // Battery, on the battery arc: a cell with its terminal, filled to
        // the charge so the badge reads as a battery and not an empty box.
        Item {
            // Mirror of the thermometer, just past where its own arc ends.
            readonly property real angle: 72 * Math.PI / 180

            width: frame.width * 0.15
            height: width
            x: frame.width / 2 + Math.cos(angle) * frame.width * 0.47 - width / 2
            y: frame.height / 2 + Math.sin(angle) * frame.width * 0.47 - height / 2

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                width: parent.width * 0.26
                height: parent.height * 0.14
                radius: height / 3
                color: root.batteryColor
            }

            Rectangle {
                id: cell

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: parent.width * 0.62
                height: parent.height * 0.8
                radius: width * 0.16
                color: "transparent"
                border.color: root.batteryColor
                border.width: Math.max(1, parent.width * 0.1)

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: cell.border.width * 1.5
                    height: (cell.height - cell.border.width * 3) * Math.max(0.08, Math.min(1, root.batteryValue / 100))
                    color: root.batteryColor
                }
            }
        }

        // ---- the dial itself ---------------------------------------------

        // The mod's art fills its 512 frame edge to edge, which leaves the
        // outer arcs nowhere to sit but on top of the dial's own ticks. The
        // dial is inset so they have a ring of their own outside it, which
        // is where the game puts them too.
        Item {
            id: dialArea

            anchors.centerIn: parent
            width: parent.width * 0.86
            height: width

            Mask {
                anchors.fill: parent
                piece: "fill"
                tint: root.plateColor
            }

            Mask {
                anchors.fill: parent
                piece: "dial-" + root.redline
                tint: root.dialColor
            }

            // The boost arc sits in the gap the dial leaves across the
            // bottom.
            Mask {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: parent.width * (128 / 512)
                piece: "turbo-dial"
                tint: root.dialColor
            }
        }

        // ---- the odometer -----------------------------------------------
        //
        // In the plate's smaller recess, the one above the spindle that held
        // the gear indicator in the game — which is where a real dashboard
        // puts its mileage. 90x62 at (211, 143) in the art's 512 frame, so
        // its middle is at 0.34 of the height.
        //
        // Sized from its width rather than the recess's height: four drums
        // across 90px leaves each about 22 wide, and a drum is 90x120, so
        // filling the recess vertically would stretch the digits. It sits
        // centred in the moulding instead.
        //
        // Before the needles: the tachometer's sweeps right across it.
        Odometer {
            id: odometer

            readonly property real cell: dialArea.width * (86 / 512) / 4

            width: dialArea.width * (86 / 512)
            height: odometer.cell * (120 / 90)
            x: dialArea.x + dialArea.width / 2 - width / 2
            y: dialArea.y + dialArea.height * (174 / 512) - height / 2

            places: 4
            value: Math.round(SystemStats.diskUsedBytes / 1e9)
        }

        // ---- needles -------------------------------------------------------
        //
        // No Behavior on rotation: these follow a sampled reading that
        // already steps, and easing it would only make the gauge lag behind
        // what it's reporting.
        Mask {
            anchors.centerIn: dialArea
            width: dialArea.width * (128 / 512)
            height: dialArea.height
            piece: "needle-turbo"
            tint: root.needleColor
            rotation: root.turboStart + root.turboSweep * Math.max(0, Math.min(1, root.turboValue / 100))
        }

        Mask {
            anchors.centerIn: dialArea
            width: dialArea.width * (128 / 512)
            height: dialArea.height
            piece: "needle-tach"
            tint: root.needleColor
            rotation: root.tachStart + root.tachSweep * Math.max(0, Math.min(1, root.tachValue / 100))
        }

        // ---- the centre readout ---------------------------------------------
        //
        // The mod's own digit art, so the number matches the dial it sits in
        // rather than being the one part set in a system font.
        //
        // Placed from the recess the plate is moulded for, measured off
        // fill.png rather than eyeballed: 194x97 at (159, 304) in the art's
        // 512 frame, so its middle is at 0.688 of the height. Setting the
        // row's top to a guessed fraction left the digits riding above the
        // moulding.
        Row {
            id: readout

            readonly property string figure: Math.round(root.tachValue).toString()

            // Shrinks to fit rather than overflowing the recess: three
            // digits and a percent sign is wider than the art's own 50px
            // cell allows for.
            readonly property real available: dialArea.width * (194 / 512) * 0.9
            readonly property real cell: Math.min(dialArea.width * (50 / 512), readout.available / (readout.figure.length + 0.8))

            anchors.horizontalCenter: dialArea.horizontalCenter
            y: dialArea.y + dialArea.height * (352.5 / 512) - height / 2
            spacing: dialArea.width * 0.004

            Repeater {
                model: readout.figure.length

                Mask {
                    required property int index

                    width: readout.cell
                    height: readout.cell * (60 / 50)
                    base: Skins.nfsGaugeDigitsDir
                    piece: readout.figure.charAt(index)
                    tint: root.dialColor
                }
            }

            // Drawn rather than drummed: the mod ships digits and nothing
            // else, so the unit is the one glyph here that can't come from
            // its art.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "%"
                color: root.dialColor
                font.pixelSize: readout.cell * 0.85
                font.bold: true
            }
        }

    }

    // One tooltip for the whole gauge rather than a zone per reading. The
    // four readings are spread over a dial, an arc across the bottom and two
    // arcs outside the ring — carving that into hit regions would be finicky
    // and would still leave the gaps between them silent.
    Item {
        id: hoverZone

        anchors.fill: parent
        readonly property bool hovered: gaugeHover.hovered

        HoverHandler {
            id: gaugeHover
        }

        Tooltip {
            target: hoverZone
            anchorTarget: root
            text: {
                // The battery line becomes one line per cell when there's
                // more than one: this machine has two, and "Batería: 42%"
                // is the pair averaged, which says nothing about which one
                // is draining.
                const battery = Battery.cells.length > 1 ? Battery.summary : Strings.tr("stats.battery") + ": " + Math.round(root.batteryValue) + "%";
                return Strings.tr("stats.cpu") + ": " + Math.round(root.tachValue) + "%\n" + Strings.tr("stats.ram") + ": " + Math.round(root.turboValue) + "%\n" + Strings.tr("stats.temp") + ": " + Math.round(SystemStats.temperature) + "°C\n" + battery + "\n" + Strings.tr("stats.disk") + ": " + Math.round(SystemStats.diskUsedBytes / 1e9) + " / " + Math.round(SystemStats.diskTotalBytes / 1e9) + " GB";
            }
        }
    }
}
