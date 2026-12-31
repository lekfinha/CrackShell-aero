import QtQuick

import qs.config
import qs.widgets
import qs.services
import qs.modules.controlPanel

// ControlPanelButton
// -------------------
// Bar button opening ControlPanel. Shows a row of four icons — volume,
// brightness, wifi, bluetooth, in that order — each with its own hover
// tooltip. Same composite pattern as SystemStatsButton's StatIcon:
// BarButtonBase's single MouseArea covers the whole button, so each
// icon needs its own tiny HoverHandler-based wrapper to get its own
// tooltip.
//
// Differs from StatIcon in one way: StatIcon always formats its tooltip
// as "N%" from a numeric value, which doesn't fit here — mute state,
// SSID, and device name aren't percentages. This takes already-
// formatted text instead.

BarButtonBase {
    id: root

    checked: controlPanel.panelOpen
    onClicked: controlPanel.panelOpen = !controlPanel.panelOpen

    component StateIcon: Item {
        id: wrap
        required property string iconName
        required property string status
        property alias size: icon.size
        readonly property bool hovered: hoverArea.hovered

        // 0..1 draws a staircase of bars instead of the icon; below zero
        // (the default) leaves the icon alone. Only wifi has a strength to
        // show, so the other three in this row never set it.
        property real signalLevel: -1

        width: icon.size
        height: icon.size

        Icon {
            id: icon
            name: wrap.iconName
            size: 16
            visible: wrap.signalLevel < 0
        }

        SignalBars {
            anchors.fill: parent
            anchors.margins: 1
            visible: wrap.signalLevel >= 0
            level: wrap.signalLevel
            color: Colors.md3.on_surface
        }

        HoverHandler {
            id: hoverArea
        }

        Tooltip {
            target: wrap
            anchorTarget: root
            text: wrap.status
        }
    }

    Row {
        spacing: 6

        StateIcon {
            iconName: Audio.currentVolumeIcon
            status: Audio.muted ? Strings.tr("bar.muted") : Math.round(Audio.volume) + "%"
        }

        StateIcon {
            // Brightness has no on/off icon swap like volume's mute —
            // same icon always, only the tooltip changes.
            iconName: "display/brightness"
            status: Math.round(Brightness.brightness) + "%"
        }

        StateIcon {
            iconName: Network.currentIcon
            // Off entirely when the radio is, so the bars don't imply a
            // link that isn't there; the icon takes over and says so.
            signalLevel: {
                // Bars only when the radio is the thing carrying traffic.
                // Off, or superseded by a cable, and the icon says which.
                if (!Network.wifiHardwareEnabled || !Network.wifiEnabled)
                    return -1;
                if (Network.wiredConnected)
                    return -1;
                return Network.connectedNetwork ? Network.connectedNetwork.signalStrength : 0;
            }
            status: {
                if (Network.wiredConnected)
                    return Strings.tr("net.ethernet");
                if (Network.connectedNetwork)
                    return `${Network.connectedNetwork.name} · ${Math.round(Network.connectedNetwork.signalStrength * 100)}%`;
                if (!Network.wifiHardwareEnabled || !Network.wifiEnabled)
                    return Strings.tr("net.disabled");
                return Strings.tr("net.enabled");
            }
        }

        StateIcon {
            iconName: Bluetooth.currentIcon
            status: {
                if (!Bluetooth.bluetoothEnabled)
                    return Strings.tr("net.disabled");
                if (Bluetooth.connectedDevice)
                    return Bluetooth.connectedDevice.name;
                return Strings.tr("net.enabled");
            }
        }
    }

    ControlPanel {
        id: controlPanel
        onDismissRequested: controlPanel.panelOpen = false
    }
}
