pragma Singleton

import QtQuick
import Quickshell

// IconSet
// -------
// Which icons the shell draws, and — for the glossy set — how far to turn
// their hue so they follow the wallpaper.
//
//   lucide  the bundled monochrome line icons, tinted to the theme
//   oxygen  KDE 4's glossy skeuomorphic set, hue-rotated to the theme
//   windows Windows 7's own art where it has a piece for the job, and Oxygen
//           for the rest: Windows ships no transport, volume or battery art.
//           Neither is hue-rotated here — a folder is yellow and the power
//           button red whatever the wallpaper
//
// Oxygen is read straight off disk rather than through the icon theme,
// deliberately: resolving by theme would mean switching the Qt icon theme
// globally and restyling every Qt application on the machine, which is a
// much bigger change than restyling this shell.
//
// Oxygen's small UI glyphs (transport, volume, battery, close, sort) stop at
// 48x48 while the object icons go to 64x64 and up, so each entry names its
// own size directory. checks/iconset.sh verifies that every file exists.
Singleton {
    id: root

    readonly property var sets: ["lucide", "oxygen", "windows"]
    readonly property string current: root.sets.indexOf(Settings.skins.iconSet) >= 0 ? Settings.skins.iconSet : root.sets[0]

    readonly property string oxygenRoot: "/usr/share/icons/oxygen/base/"

    // Keys are our own bundled names (assets/icons/<key>.svg); values are
    // paths under oxygenRoot, without the extension. A name that's absent
    // falls back to the bundled icon.
    readonly property var oxygen: ({
        "actions/check": "64x64/actions/dialog-ok",
        "actions/circle-plus": "48x48/actions/list-add",
        "actions/x": "48x48/actions/dialog-close",
        "battery/vertical-1": "48x48/status/battery-020",
        "battery/vertical-2": "48x48/status/battery-040",
        "battery/vertical-3": "48x48/status/battery-060",
        "battery/vertical-4": "48x48/status/battery-100",
        "battery/vertical-charging": "48x48/status/battery-100-charging",
        "battery/vertical-exclamation": "48x48/status/battery-caution",
        "battery/vertical-off": "48x48/status/battery-missing",
        "bluetooth/connected": "64x64/apps/preferences-system-bluetooth",
        "bluetooth/off": "64x64/apps/preferences-system-bluetooth-inactive",
        "bluetooth/on": "64x64/apps/preferences-system-bluetooth",
        "bluetooth/state-connected": "48x48/actions/network-connect",
        "bluetooth/state-paired": "64x64/apps/preferences-system-bluetooth-inactive",
        "bluetooth/state-unpaired": "48x48/actions/network-disconnect",
        "common/about": "64x64/actions/help-about",
        "common/apps": "64x64/categories/applications-other",
        "common/back": "64x64/actions/go-previous",
        "common/calculator": "64x64/apps/accessories-calculator",
        "common/calendar": "64x64/apps/office-calendar",
        "common/check": "64x64/actions/dialog-ok",
        "common/circle-check": "64x64/actions/dialog-ok-apply",
        "common/circle-x": "64x64/actions/dialog-cancel",
        "common/clipboard": "64x64/actions/edit-paste",
        "common/clock": "64x64/apps/clock",
        "common/coins": "48x48/actions/view-currency-list",
        "common/emoji": "64x64/emotes/face-smile",
        "common/folder-open": "64x64/places/folder",
        "common/forward": "64x64/actions/go-next",
        "common/gestures": "64x64/devices/input-tablet",
        "common/globe": "64x64/actions/globe",
        "common/keyboard": "64x64/devices/input-keyboard",
        "common/lock": "48x48/status/object-locked",
        "common/lock-open": "48x48/status/object-unlocked",
        "common/monitor-off": "64x64/apps/preferences-desktop-screensaver",
        "common/monitor": "64x64/devices/video-display",
        "common/music": "64x64/devices/audio-headphones",
        "common/nerdfont": "64x64/apps/preferences-desktop-font",
        "common/pomodoro": "64x64/actions/chronometer",
        "common/refresh": "64x64/actions/view-refresh",
        "common/reminder": "64x64/actions/appointment-new",
        "common/ruler": "48x48/actions/measure",
        "common/selection": "48x48/actions/select-rectangular",
        "common/session": "64x64/actions/system-switch-user",
        "common/settings": "64x64/categories/applications-system",
        "common/shell": "64x64/apps/utilities-terminal",
        "common/trash": "64x64/places/user-trash",
        "common/wallpaper": "64x64/apps/preferences-desktop-wallpaper",
        "common/window": "64x64/apps/preferences-system-windows",
        "common/wm": "64x64/apps/preferences-system-windows",
        "common/workspace": "64x64/apps/preferences-desktop-display",
        "common/x": "48x48/actions/dialog-close",
        "display/blue-light-filter": "48x48/status/weather-clear-night",
        "display/brightness": "48x48/status/weather-clear",
        "hardware/cpu": "64x64/devices/cpu",
        "hardware/gpu": "64x64/devices/video-display",
        "hardware/hard-drive": "64x64/devices/drive-harddisk",
        "hardware/memory-stick": "64x64/devices/audio-card",
        "media/colorpicker": "48x48/actions/color-picker",
        "media/headphones": "64x64/devices/audio-headphones",
        "media/lyrics": "64x64/actions/view-media-lyrics",
        "media/music": "64x64/devices/multimedia-player",
        "media/next": "48x48/actions/media-skip-forward",
        "media/ocr": "64x64/devices/scanner",
        "media/pause": "48x48/actions/media-playback-pause",
        "media/play": "48x48/actions/media-playback-start",
        "media/previous": "48x48/actions/media-skip-backward",
        "media/qr-code": "48x48/actions/view-barcode",
        "media/record": "48x48/actions/media-record",
        "media/repeat": "48x48/actions/media-playlist-repeat",
        "media/repeat-off": "48x48/actions/media-playlist-repeat",
        "media/screenshot": "64x64/apps/ksnapshot",
        "media/setlist": "64x64/actions/view-media-playlist",
        "media/transcript": "64x64/mimetypes/application-x-subrip",
        "media/shuffle": "48x48/actions/media-playlist-shuffle",
        "media/shuffle-off": "48x48/actions/media-playlist-shuffle",
        "media/sliders-horizontal": "48x48/actions/view-media-equalizer",
        "media/speaker": "64x64/apps/preferences-desktop-sound",
        "media/visualizer": "48x48/actions/view-media-visualization",
        "media/volume": "48x48/status/audio-volume-low",
        "media/volume-1": "48x48/status/audio-volume-medium",
        "media/volume-2": "48x48/status/audio-volume-high",
        "media/volume-off": "48x48/status/audio-volume-muted",
        "media/volume-x": "48x48/status/audio-volume-muted",
        "network/ethernet": "64x64/devices/network-wired",
        "network/lock": "48x48/status/object-locked",
        "network/lock-open": "48x48/status/object-unlocked",
        "network/rss": "64x64/apps/akregator",
        "network/wifi": "64x64/devices/network-wireless-connected-100",
        "network/wifi-0": "64x64/devices/network-wireless-connected-00",
        "network/wifi-1": "64x64/devices/network-wireless-connected-25",
        "network/wifi-2": "64x64/devices/network-wireless-connected-50",
        "network/wifi-off": "64x64/devices/network-wireless-disconnected",
        "notifications/bell": "64x64/apps/preferences-desktop-notification-bell",
        "notifications/bell-dot": "64x64/apps/preferences-desktop-notification-bell",
        "notifications/bell-off": "64x64/status/user-busy",
        "notifications/clear": "48x48/actions/edit-clear-list",
        "notifications/zzz": "64x64/status/user-away",
        "power/hibernate": "64x64/actions/system-suspend-hibernate",
        "power/lock": "64x64/actions/system-lock-screen",
        "power/log-out": "64x64/actions/system-log-out",
        "power/reboot": "64x64/actions/system-reboot",
        "power/shutdown": "64x64/actions/system-shutdown",
        "power/suspend": "64x64/actions/system-suspend",
        "search/abc": "64x64/apps/accessories-character-map",
        "search/calculator": "64x64/apps/accessories-calculator",
        "search/filter-off": "48x48/actions/view-filter",
        "search/image": "64x64/mimetypes/image-x-generic",
        "search/layout-grid": "32x32/actions/view-list-icons",
        "search/layout-list": "48x48/actions/view-list-details",
        "search/search": "64x64/actions/edit-find",
        "search/sort-0-9": "48x48/actions/format-list-ordered",
        "search/sort-9-0": "48x48/actions/format-list-ordered",
        "search/sort-a-z": "64x64/apps/accessories-character-map",
        "search/sort-ascending": "48x48/actions/view-sort-ascending",
        "search/sort-descending": "48x48/actions/view-sort-descending",
        "search/sort-z-a": "64x64/apps/accessories-character-map"
        })

    // Paths under assets/icons/, layered over oxygen. Only imageres: shell32's
    // are dithered down to a few colours.
    readonly property var windows: ({
        "common/about": "windows/7/imageres/81.png",
        // These from the Win7 icon theme Dolphin uses.
        "common/calculator": "windows/7/plasma/calculator.png",
        "common/emoji": "windows/7/plasma/smile.png",
        "common/gestures": "windows/7/plasma/tablet.png",
        "common/globe": "windows/7/plasma/globe.png",
        "common/pomodoro": "windows/7/plasma/chronometer.png",
        "media/colorpicker": "windows/7/plasma/color-picker.png",
        "media/qr-code": "windows/7/plasma/qr.png",
        "search/calculator": "windows/7/plasma/calculator.png",
        "media/setlist": "windows/7/plasma/playlist.png",
        "media/transcript": "windows/7/plasma/subtitles.png",
        "common/apps": "windows/7/imageres/100.png",
        "common/circle-check": "windows/7/imageres/106.png",
        "common/circle-x": "windows/7/imageres/98.png",
        "common/folder-open": "windows/7/imageres/3.png",
        "common/keyboard": "windows/7/imageres/182.png",
        "common/lock": "windows/7/imageres/59.png",
        "common/monitor-off": "windows/7/imageres/101.png",
        "common/monitor": "windows/7/imageres/110.png",
        "common/music": "windows/7/imageres/1004.png",
        "common/nerdfont": "windows/7/imageres/124.png",
        "common/session": "windows/7/imageres/88.png",
        "common/trash": "windows/7/imageres/55.png",
        "common/wallpaper": "windows/7/imageres/197.png",
        "common/window": "windows/7/imageres/15.png",
        "common/wm": "windows/7/imageres/1021.png",
        "common/workspace": "windows/7/imageres/109.png",
        "hardware/cpu": "windows/7/imageres/150.png",
        "hardware/hard-drive": "windows/7/imageres/32.png",
        "media/music": "windows/7/imageres/85.png",
        "media/ocr": "windows/7/imageres/95.png",
        "media/record": "windows/7/imageres/46.png",
        "media/repeat-one": "media/aero/repeat-one.png",
        "media/screenshot": "windows/7/imageres/57.png",
        "network/lock": "windows/7/imageres/59.png",
        "network/rss": "windows/7/rss.png",
        "search/image": "windows/7/imageres/72.png",
        "search/search": "windows/7/imageres/177.png"
        })

    // States that share their art with the "on" version, told apart by losing
    // their colour.
    readonly property var muted: ["media/shuffle-off", "media/repeat-off", "search/filter-off", "notifications/bell"]

    function isWindows(name) {
        const art = root.windows[name];
        if (root.current !== "windows" || art === undefined)
            return false;
        return Skins.has(art.startsWith("media/aero/") ? "media/aero" : art.startsWith("windows/7/imageres/") ? "windows" : "windows/plasma");
    }

    // A device gives a generic icon — a drive, a phone — but also its name,
    // and some names deserve better.
    function forDevice(text, icon) {
        if (/ipod/i.test(text))
            return "multimedia-player-ipod-mini-blue";
        if (/wacom|intuos|cintiq/i.test(text))
            return "input-tablet";
        return icon;
    }

    // The pack's own full-colour art, by its Oxygen stand-in when the pack
    // isn't installed. Keeps its colours: a sun is yellow.
    readonly property var standIns: ({
            "weather/aero/cloudy.png": "48x48/status/weather-many-clouds",
            "weather/aero/day-clear.png": "48x48/status/weather-clear",
            "weather/aero/day-partly-cloudy.png": "48x48/status/weather-few-clouds",
            "weather/aero/default.png": "48x48/status/weather-clouds",
            "weather/aero/drizzle.png": "48x48/status/weather-showers-scattered",
            "weather/aero/fog.png": "48x48/status/weather-fog",
            "weather/aero/hail.png": "48x48/status/weather-hail",
            "weather/aero/night-clear.png": "48x48/status/weather-clear-night",
            "weather/aero/night-partly-cloudy.png": "48x48/status/weather-few-clouds-night",
            "weather/aero/overcast.png": "48x48/status/weather-overcast",
            "weather/aero/rain.png": "48x48/status/weather-showers",
            "weather/aero/sleet.png": "48x48/status/weather-snow-rain",
            "weather/aero/snow.png": "48x48/status/weather-snow",
            "weather/aero/sprinkle.png": "48x48/status/weather-showers-scattered",
            "weather/aero/thunderstorm.png": "48x48/status/weather-storm",
            "weather/aero/wind.png": "48x48/status/weather-clouds",
            "netmeter/down.png": "64x64/actions/go-down",
            "netmeter/up.png": "64x64/actions/go-up"
        })

    function isStandIn(name) {
        return root.standIns[name] !== undefined && !Skins.has(name.startsWith("netmeter/") ? "netmeter" : "weather/aero");
    }

    function has(name) {
        return root.isStandIn(name) || root.isWindows(name) || (root.current !== "lucide" && root.oxygen[name] !== undefined);
    }

    function pathFor(name) {
        if (root.isWindows(name))
            return "file://" + Quickshell.shellDir + "/assets/icons/" + root.windows[name];
        return "file://" + root.oxygenRoot + (root.isStandIn(name) ? root.standIns[name] : root.oxygen[name]) + ".png";
    }

    // Oxygen's palette sits around a cool blue; this is where it's taken to
    // be, so a theme at the same hue leaves the art untouched.
    readonly property real referenceHue: 210 / 360

    // HueSaturation takes a signed offset, and hslHue is 0..1 around the
    // wheel, so the shortest way round is what's wanted — not the raw
    // difference, which would spin the long way for half of all wallpapers.
    readonly property real hueShift: {
        if (root.current === "windows")
            return 0;
        const delta = Qt.color(Colors.md3.primary).hslHue - root.referenceHue;
        if (delta > 0.5)
            return delta - 1;
        if (delta < -0.5)
            return delta + 1;
        return delta;
    }
}
