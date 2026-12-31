import QtQuick
import Quickshell
import qs.modules.windows
import qs.config
import qs.widgets
import qs.services

BarButtonBase {
    id: root

    readonly property string diskSummary: Strings.tr("stats.diskActivity").arg(Math.round(SystemStats.diskActivity)).arg(Network.formatRate(SystemStats.diskReadRate)).arg(Network.formatRate(SystemStats.diskWriteRate))

    onClicked: root.checked ? close() : open(root)

    function open() {
        root.checked = true;
    }

    function close() {
        root.checked = false;
    }

    // Icon + hover-wrapper + tooltip, repeated per stat. Item/Icon have no
    // hover state of their own (the button's MouseArea covers the whole
    // button), so each one gets its own tiny hover-tracking wrapper —
    // same composite pattern as Widgets_reference.md.
    component StatIcon: Item {
        id: wrap
        required property string iconName
        required property real value
        // Every stat here was a percentage until the CPU temperature
        // joined them, which is the one that isn't.
        property string unit: "%"
        property alias size: icon.size

        // The number is the default, but a stat with more to say can
        // replace it — the battery icon is one reading of two cells.
        property string tooltipText: Math.round(wrap.value) + wrap.unit

        width: icon.size
        height: icon.size
        readonly property bool hovered: hoverArea.hovered

        Icon {
            id: icon
            name: wrap.iconName
            size: 16
        }

        HoverHandler {
            id: hoverArea
        }

        Tooltip {
            target: wrap
            anchorTarget: root
            text: wrap.tooltipText
        }
    }

    DismissablePopup {
        id: popup

        open: root.checked
        onDismissRequested: root.checked = false

        target: root

        // Memory is conventionally shown in binary GiB (matches free/htop),
        // disk capacity in decimal GB (matches how drives are marketed/df -H).
        // Kept here rather than in the service since "what's the normal unit"
        // is a display decision, not something SystemStats should bake in.
        function formatGiB(bytes) {
            return (bytes / (1024 * 1024 * 1024)).toFixed(1) + " GB";
        }

        function formatGB(bytes) {
            return (bytes / (1000 * 1000 * 1000)).toFixed(1) + " GB";
        }

        // Only celsius comes from SystemStats — fahrenheit/kelvin are pure
        // math, so they're derived here rather than the service tracking
        // three redundant copies of the same reading.
        function toFahrenheit(celsius) {
            return celsius * 9 / 5 + 32;
        }

        function toKelvin(celsius) {
            return celsius + 273.15;
        }

        // One width for the tiles beside the dashboard, so resizing them
        // later is a single change here.
        readonly property real statCellSize: 100
        readonly property real statSpacing: 8

        // Just the dashboard. Temperature, battery, GPU and disk all used
        // to sit beside it as separate tiles; it carries the first two on
        // its outer arcs, the disk on its odometer, and names all of them
        // on hover, so the tiles were repeating what it already showed.
        Column {
            spacing: popup.statSpacing

            // Two dashboards to choose from, same readings: the Windows
            // 7 gadget's pair of dials, or the Need for Speed rev
            // counter, which also carries temperature and battery on its
            // outer arcs. Click to switch.
            Loader {
                sourceComponent: Skins.dashboard === "plain" ? plainDash : Skins.dashboard === "nfs" ? nfsDash : classicDash

                MouseArea {
                    anchors.fill: parent
                    onClicked: Skins.cycleDashboard()
                }
            }

            ActivityBar {
                id: diskBar

                width: parent.width
                label: Strings.tr("stats.disk")
                value: SystemStats.diskActivity
                fill: Colors.md3.primary

                readonly property bool hovered: diskHover.hovered

                HoverHandler {
                    id: diskHover
                }

                Tooltip {
                    target: diskBar
                    text: root.diskSummary
                }
            }

            // Only where something says how busy it is.
            ActivityBar {
                width: parent.width
                visible: SystemStats.gpuAvailable
                label: "GPU"
                value: SystemStats.gpuUsage
                fill: "#6fd35a" // apart from the disk's on any wallpaper
            }

            // The numbers the dials can't show: the dial faces carry a
            // 0-100 scale and nothing else.
            Row {
                spacing: popup.statSpacing

                Text {
                    text: (SystemStats.cpuMaxFrequencyMHz / 1000).toFixed(1) + " GHz · " + SystemStats.cpuCoreCount + " cores"
                    color: Colors.md3.on_surface_variant
                    font.pixelSize: 11
                }

                Text {
                    text: popup.formatGiB(SystemStats.memoryTotalBytes)
                    color: Colors.md3.on_surface_variant
                    font.pixelSize: 11
                }
            }

            AeroButton {
                width: parent.width
                iconName: "hardware/cpu"
                text: Strings.tr("stats.taskManager")
                onClicked: {
                    root.close();
                    Windows.taskManager = true;
                }
            }
        }
    }

    Row {
        spacing: 6

        StatIcon {
            iconName: "hardware/cpu"
            value: SystemStats.cpuUsage
        }

        Text {
            text: Math.round(SystemStats.cpuUsage) + "%"
            color: Colors.md3.on_surface
            font.pixelSize: 12
        }

        StatIcon {
            iconName: "hardware/memory-stick"
            value: SystemStats.memoryUsage
        }

        Text {
            text: Math.round(SystemStats.memoryUsage) + "%"
            color: Colors.md3.on_surface
            font.pixelSize: 12
        }

        // How busy, not how full: that one is on the odometer.
        StatIcon {
            iconName: "hardware/hard-drive"
            value: SystemStats.diskActivity
            tooltipText: root.diskSummary
        }

        // Changes every second, so it keeps the room of two digits rather
        // than pushing its neighbours about.
        Text {
            width: Math.max(implicitWidth, twoDigits.width)
            text: Math.round(SystemStats.diskActivity) + "%"
            color: Colors.md3.on_surface
            font.pixelSize: 12

            TextMetrics {
                id: twoDigits
                text: "88%"
                font.pixelSize: 12
            }
        }

        StatIcon {
            iconName: "weather/thermometer"
            value: SystemStats.temperature
            unit: "°C"
        }

        Text {
            text: Math.round(SystemStats.temperature) + "°"
            color: Colors.md3.on_surface
            font.pixelSize: 12
        }

        // One icon, both cells. The percentage beside it is the pair
        // added up (UPower's composite device), which is the number you
        // want at a glance; the tooltip is where "which one" lives.
        StatIcon {
            visible: Battery.available
            iconName: Battery.iconName
            value: Battery.percentage
            tooltipText: Battery.cells.length > 1 ? Battery.summary : Math.round(Battery.percentage) + "%"
        }

        Text {
            visible: Battery.available
            text: Math.round(Battery.percentage) + "%"
            color: Colors.md3.on_surface
            font.pixelSize: 12
        }
    }

    Component {
        id: classicDash

        DashGauges {
            cpuValue: SystemStats.cpuUsage
            memValue: SystemStats.memoryUsage
        }
    }

    // The same four readings without anybody's art.
    Component {
        id: plainDash

        Grid {
            columns: 2
            spacing: 8

            StatGauge {
                iconName: "hardware/cpu"
                percentage: SystemStats.cpuUsage
                label: "CPU"
            }

            StatGauge {
                iconName: "hardware/memory-stick"
                percentage: SystemStats.memoryUsage
                label: "RAM"
            }

            StatGauge {
                iconName: "weather/thermometer"
                percentage: Math.min(100, SystemStats.temperature)
                label: Math.round(SystemStats.temperature) + "°C"
                showPercentageInGap: false
            }

            StatGauge {
                visible: Battery.available
                iconName: Battery.iconName
                percentage: Battery.percentage
                label: Strings.tr("stats.battery")
            }
        }
    }

    Component {
        id: nfsDash

        NfsGauge {
            implicitWidth: 230
            implicitHeight: 230
        }
    }
}
