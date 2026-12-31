import QtQuick

import qs.config
import qs.services
import qs.widgets

// NetworkUsageMeter
// -----------------
// ControlPanel content slice, sitting directly under WifiSection: live
// down/up rates for whichever interface currently carries the default
// route, plus a rolling bar graph of the last minute.
//
// Deliberately not a child of WifiSection even though it reads as part of
// it — WifiSection's height already animates around its inline network
// dropdown, and threading a second variable-height block through that
// calculation buys nothing the parent Column doesn't give for free.

Item {
    id: root

    implicitHeight: 52

    // Sampling costs a subprocess per tick, so it only runs while this is
    // actually on screen. `visible` is false for the whole subtree while the
    // panel window is unmapped, which is exactly the condition wanted.
    onVisibleChanged: Network.usageMonitored = visible
    Component.onCompleted: Network.usageMonitored = visible

    Gloss {
        anchors.fill: parent
        radius: 16
        color: Colors.md3.surface_container_high

        // --- rates ------------------------------------------------------
        Column {
            id: readouts
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                // One delegate for both directions: the two rows differ only
                // in their arrow, their value and their tooltip, and a shared
                // delegate keeps them aligned on the same column widths
                // without hand-tuned margins.
                model: [
                    {
                        icon: "netmeter/down.png",
                        rate: Network.downloadBps,
                        key: "net.usage.download"
                    },
                    {
                        icon: "netmeter/up.png",
                        rate: Network.uploadBps,
                        key: "net.usage.upload"
                    }
                ]

                delegate: Row {
                    id: rateRow
                    required property var modelData
                    spacing: 6

                    // Tooltip needs a `hovered` bool on its target; plain
                    // content has none, so this is the hover-wrapper pattern
                    // Tooltip.qml documents, applied to the whole row rather
                    // than the 13px arrow to give it a sane hit area.
                    readonly property bool hovered: rateHover.hovered

                    HoverHandler {
                        id: rateHover
                    }

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: rateRow.modelData.icon
                        size: 13
                        // Win7 gadget art, already glossy and already
                        // colour-coded green-up / blue-down. Tinting would
                        // flatten it to a silhouette, same reasoning the
                        // glossy Oxygen path in Icon.qml uses.
                        tint: false
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: Colors.md3.on_surface
                        font.pixelSize: 12
                        text: Network.formatRate(rateRow.modelData.rate)
                    }

                    Tooltip {
                        target: rateRow
                        text: Strings.tr(rateRow.modelData.key)
                    }
                }
            }
        }

        // --- rolling graph ------------------------------------------------
        Item {
            id: graph
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.left: readouts.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 34

            readonly property bool hovered: graphHover.hovered

            HoverHandler {
                id: graphHover
            }

            // Scaled to the busiest sample in the window rather than to a
            // fixed ceiling: a link can idle at a few hundred B/s or peak at
            // 100 MiB/s, and any constant full-scale value makes the graph
            // useless at one end or the other. The 1-byte floor just keeps
            // the division safe while everything is zero.
            readonly property real peak: Math.max(1, ...Network.usageHistory.map(s => s.down + s.up))

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: Colors.md3.surface_container_highest
            }

            Row {
                anchors.fill: parent
                anchors.margins: 2
                // Right-aligned so a partly-filled window grows leftward from
                // "now" instead of sitting against the left edge and jumping
                // once it fills up.
                layoutDirection: Qt.RightToLeft
                spacing: 1

                Repeater {
                    model: [...Network.usageHistory].reverse()

                    delegate: Item {
                        id: bar
                        required property var modelData
                        // The graph is sized in pixels, not in samples, so the
                        // bars divide whatever width is left between them.
                        width: (graph.width - 4 - (Settings.network.historySamples - 1)) / Settings.network.historySamples
                        height: parent.height

                        Column {
                            anchors.bottom: parent.bottom
                            width: parent.width

                            // Upload stacks on top of download so the two read
                            // as one total-throughput bar, which is how the
                            // Win7 meters this is modelled on drew it.
                            Rectangle {
                                width: parent.width
                                height: Math.round(bar.height * bar.modelData.up / graph.peak)
                                color: Colors.md3.tertiary
                            }

                            Rectangle {
                                width: parent.width
                                height: Math.round(bar.height * bar.modelData.down / graph.peak)
                                color: Colors.md3.primary
                            }
                        }
                    }
                }
            }

            Tooltip {
                target: graph
                text: Strings.tr("net.usage.title")
            }
        }
    }
}
