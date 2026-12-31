pragma Singleton

import Quickshell
import Quickshell.Services.UPower
import qs.config

Singleton {
    id: root

    // UPower's display device is the *composite* of every battery, which
    // is the right number to show (this machine's two cells add up to
    // 78Wh and the bar should say so) but hides which cell is doing what:
    // a ThinkPad discharges one and charges the other, separately.
    readonly property UPowerDevice device: UPower.displayDevice

    // Every real battery, in a stable order, so the tooltip can name them
    // "1" and "2" and have that mean the same thing each time.
    readonly property var cells: {
        const out = [];
        for (const d of UPower.devices.values) {
            if (d.isLaptopBattery && d !== UPower.displayDevice)
                out.push(d);
        }
        out.sort((a, b) => (a.nativePath ?? "").localeCompare(b.nativePath ?? ""));
        return out;
    }

    function cellState(cell) {
        if (cell.state === UPowerDeviceState.Charging)
            return Strings.tr("battery.charging");
        if (cell.state === UPowerDeviceState.FullyCharged)
            return Strings.tr("battery.full");
        if (cell.state === UPowerDeviceState.Discharging)
            return Strings.tr("battery.discharging");
        return Strings.tr("battery.idle");
    }

    // "Batería 1 · 5% · cargando" per line, for a tooltip.
    readonly property string summary: {
        const lines = [];
        for (let i = 0; i < root.cells.length; i++) {
            const cell = root.cells[i];
            lines.push(Strings.tr("battery.cell") + " " + (i + 1) + " \u00b7 " + Math.round(cell.percentage * 100) + "% \u00b7 " + root.cellState(cell));
        }
        return lines.join("\n");
    }

    // Desktops without a battery still get a displayDevice from UPower,
    // so gate everything on isLaptopBattery rather than just null-checking.
    readonly property bool available: device !== null && device.isLaptopBattery

    readonly property real percentage: available ? device.percentage * 100 : 0
    readonly property bool charging: available && device.state === UPowerDeviceState.Charging
    readonly property bool plugged: available && device.state !== UPowerDeviceState.Discharging

    readonly property string iconName: {
        if (!available)
            return "battery/vertical-off";

        if (percentage >= 100)
            return "battery/vertical-4";
        if (charging)
            return "battery/vertical-charging";
        if (percentage >= 80)
            return "battery/vertical-4";
        if (percentage >= 60)
            return "battery/vertical-3";
        if (percentage >= 40)
            return "battery/vertical-2";
        if (percentage >= 20)
            return "battery/vertical-1";
        if (percentage >= 1)
            return "battery/vertical-exclamation";
        return "battery/vertical-off";
    }
}
