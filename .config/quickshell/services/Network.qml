pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

import qs.config

// Thin wrapper around Quickshell's Networking module (NetworkManager
// backend). Finds the first Wifi-type device and exposes it, plus the
// bits ControlPanel's Wifi slice needs: an overall status icon, the
// active connection (if any), and the available-network list sorted by
// signal strength.
//
// Only handles a single wifi adapter — same single-device assumption as
// Brightness.qml's backlight detection. If you have more than one wifi
// card, `device` just picks the first one Networking reports.
Singleton {
    id: root

    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled

    // Read directly, don't mirror into a local property — a local
    // property with a two-way sync (bind in, write back on change)
    // breaks its own binding the moment toggleWifiEnabled() assigns to
    // it, so external wifi-state changes (toggled via nmcli, a kill
    // switch, etc.) would stop showing up here after the first local
    // toggle. Same reasoning Bluetooth.qml's bluetoothEnabled already
    // uses — this should have matched that from the start.
    readonly property bool wifiEnabled: Networking.wifiEnabled

    readonly property var device: {
        const wifiDevices = Networking.devices.values.filter(d => d.type === DeviceType.Wifi);
        return wifiDevices.length > 0 ? wifiDevices[0] : null;
    }

    // The wired side, which this used to ignore entirely: plugged into
    // ethernet the bar had nothing to say, because every reading here was
    // about the wifi radio — and that radio reports "unavailable" while the
    // cable is doing the work.
    readonly property var wiredDevice: {
        const wired = Networking.devices.values.filter(d => d.type === DeviceType.Wired);
        return wired.length > 0 ? wired[0] : null;
    }

    readonly property bool wiredConnected: root.wiredDevice?.connected ?? false

    // Sorted strongest-first. .values is required for the same reason
    // Audio.qml's availableSinks needs it — networks is an ObjectModel,
    // not a plain array, and .values is Quickshell's reactive view of
    // one as a real list.
    //
    // Also explicitly reads device.state, otherwise unused here — forces
    // a re-sort whenever the device's own connection state changes,
    // rather than relying solely on nested reactivity through each
    // network's own properties, which is the suspected source of the
    // "connected network doesn't update until restart" staleness.
    readonly property var sortedNetworks: {
        if (!device)
            return [];
        const _stateDependency = device.state;
        return [...device.networks.values].sort((a, b) => b.signalStrength - a.signalStrength);
    }

    // Same explicit device.state read here too — connectedNetwork should
    // already reactively depend on each network's .connected via the
    // .find() below, but that depends on property-change notifications
    // propagating correctly through networks.values -> sort -> find, a
    // chain that's a few layers deeper than a plain property binding.
    // This is a belt-and-suspenders forced dependency on top of that,
    // not a replacement for figuring out if the deeper chain is actually
    // the gap — worth removing once confirmed one way or the other.
    readonly property var connectedNetwork: {
        const _stateDependency = device?.state;
        return sortedNetworks.find(n => n.connected) ?? null;
    }

    // --- toggling wifi on/off -------------------------------------------
    //
    // No-ops if the hardware kill switch is engaged — the software
    // toggle can't override that regardless, so flipping it would just
    // be a lie to the UI.
    function toggleWifiEnabled() {
        if (!wifiHardwareEnabled)
            return;
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // Scanning burns a bit of power and isn't needed unless something is
    // actually showing the network list — caller (WifiSection) turns
    // this on/off as its dropdown expands/collapses.
    function setScanning(enabled) {
        if (device)
            device.scannerEnabled = enabled;
    }

    // WifiDevice only exposes scannerEnabled as a bool, not a one-shot
    // "scan now" action. Toggling off then back on is the closest
    // equivalent to a manual refresh.
    function rescan() {
        if (!device)
            return;
        device.scannerEnabled = false;
        rescanTimer.restart();
    }

    Timer {
        id: rescanTimer
        interval: 150
        onTriggered: if (root.device)
            root.device.scannerEnabled = true
    }

    function connectToNetwork(network) {
        network.connect();
    }

    // --- icon selection --------------------------------------------------
    //
    // Single overall-status icon for the bar button / section header.
    // Per-entry icons in the dropdown list are computed separately since
    // they reflect each network's own signal, not the active connection.
    function iconForSignal(strength) {
        if (strength < 0.25)
            return "network/wifi-0";
        if (strength < 0.5)
            return "network/wifi-1";
        if (strength < 0.75)
            return "network/wifi-2";
        return "network/wifi";
    }

    // Whatever is actually carrying traffic. The cable wins outright rather
    // than only when the radio has nothing: NetworkManager leaves wlan0
    // reporting connected while ethernet does the work, so deferring to the
    // radio left a wifi meter on screen with nothing behind it.
    readonly property string currentIcon: {
        if (root.wiredConnected)
            return "network/ethernet";
        if (!wifiHardwareEnabled || !wifiEnabled)
            return "network/wifi-off";
        if (connectedNetwork)
            return iconForSignal(connectedNetwork.signalStrength);
        return "network/wifi";
    }

    // Owe (opportunistic wireless encryption) technically encrypts the
    // link without requiring a password from the user — treating it as
    // "protected" here is a simplification for the lock icon; adjust if
    // you'd rather distinguish "has a password prompt" from "is
    // encrypted at all".
    function isSecured(network) {
        return network.security !== WifiSecurityType.Open;
    }

    // --- live throughput -------------------------------------------------
    //
    // NetworkManager tracks connections, not bytes, so Quickshell.Networking
    // has nothing to offer here — the counters come from /proc/net/dev and
    // are turned into a rate by differencing two reads.
    //
    // Only the default route's interface is measured, not the sum of every
    // device: summing double-counts anything bridged or tunnelled (a VPN's
    // tun0 carries the same bytes as the wlan0 underneath it) and adds
    // loopback traffic, which is not "network usage" in any sense a user
    // cares about. The interface is re-resolved on every tick so unplugging
    // the cable moves the meter to wifi on its own, with no extra plumbing.

    property real downloadBps: 0
    property real uploadBps: 0

    // Rolling window of {down, up} samples, oldest first, for the graph.
    // A plain array reassigned wholesale rather than a ListModel: at one
    // sample a second the cost of rebuilding it is irrelevant, and a
    // reassignment is what makes a Repeater bound to it redraw.
    property var usageHistory: []

    // Sampling is off unless something is actually looking at it — the
    // control panel is closed most of the time, and a shell process a
    // second for a meter nobody can see is pure waste. Same opt-in shape
    // as setScanning() above.
    property bool usageMonitored: false
    onUsageMonitoredChanged: if (!usageMonitored) {
        // Drop the previous counters, otherwise the first sample after the
        // panel reopens would report everything that moved while it was
        // shut as if it had happened in one second.
        root._prevRx = -1;
        root._prevTx = -1;
    }

    property real _prevRx: -1
    property real _prevTx: -1
    property real _prevSampleMs: 0

    Timer {
        interval: Settings.network.sampleIntervalMs
        running: root.usageMonitored
        repeat: true
        triggeredOnStart: true
        onTriggered: usageProc.running = true
    }

    Process {
        id: usageProc
        command: ["sh", "-c", "i=$(ip route get 1.1.1.1 2>/dev/null | grep -o ' dev [^ ]*' | head -1 | cut -d' ' -f3); [ -n \"$i\" ] || i=$(ip -o link show up 2>/dev/null | awk -F': ' '$2!=\"lo\"{print $2; exit}'); sed 's/:/ /' /proc/net/dev | awk -v i=\"$i\" '$1==i {print $2, $10}'"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(/\s+/).map(Number);
                if (parts.length < 2 || parts.some(isNaN))
                    return;

                const now = Date.now();
                const rx = parts[0];
                const tx = parts[1];

                // Measure against the wall clock rather than the timer's
                // nominal interval: the timer is best-effort and a sample
                // that arrives late would otherwise read as a burst.
                const elapsed = (now - root._prevSampleMs) / 1000;

                // A negative delta means the counters restarted under us —
                // the interface changed, or the 32-bit counter wrapped on an
                // older kernel. Treat it as a fresh start instead of
                // reporting a nonsense rate.
                if (root._prevRx >= 0 && elapsed > 0 && rx >= root._prevRx && tx >= root._prevTx) {
                    root.downloadBps = (rx - root._prevRx) / elapsed;
                    root.uploadBps = (tx - root._prevTx) / elapsed;

                    const history = root.usageHistory.slice(-(Settings.network.historySamples - 1));
                    history.push({
                        down: root.downloadBps,
                        up: root.uploadBps
                    });
                    root.usageHistory = history;
                }

                root._prevRx = rx;
                root._prevTx = tx;
                root._prevSampleMs = now;
            }
        }
    }

    // Binary units (KiB/s, not kB/s) to match how every other size in this
    // shell is read off /proc — the kernel's counters are bytes and the rest
    // of the system talks in powers of two.
    function formatRate(bytesPerSecond) {
        const units = ["B/s", "KiB/s", "MiB/s", "GiB/s"];
        let value = Math.max(0, bytesPerSecond);
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        // One decimal below 10 only: "9.4 MiB/s" is useful precision,
        // "943.2 KiB/s" is just noise in a 40px-tall card.
        return `${value < 10 && unit > 0 ? value.toFixed(1) : Math.round(value)} ${units[unit]}`;
    }
}
