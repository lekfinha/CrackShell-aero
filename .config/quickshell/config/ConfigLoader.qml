pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias adapter: adapter

    Timer {
        id: writer
        interval: 50
        onTriggered: fileView.writeAdapter()
    }

    FileView {
        id: fileView

        path: Qt.resolvedUrl("config.json")
        watchChanges: true

        // One write for everything set in the same go, and no reading back
        // while there is one to come. Writing at every property meant
        // reloading a file that had the first change and not yet the
        // second, which put the second one back as it was.
        onFileChanged: if (!writer.running)
            reload()
        onAdapterUpdated: writer.restart()

        // If config.json doesn't exist yet (fresh install), write out the defaults below
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                writeAdapter();
            }
        }

        JsonAdapter {
            id: adapter

            property JsonObject bar: JsonObject {
                property int height: 30
                property int margin: 0
                property int spacing: 4
                property int radius: 8

                // "top" or "bottom". Read it through Settings.barAtBottom.
                property string position: "top"

                // Output names (e.g. "eDP-1") the bar is hidden on. A plain
                // var array for the same reason Reminders uses one — a list
                // with no fixed count, which JsonAdapter supports directly.
                property var hiddenScreens: []

                // How opaque the bar's glass is, 0..1. Exposed because the
                // right value depends on the wallpaper as much as on taste:
                // a busy photo needs more cover than a flat one.
                property real glassOpacity: 0.55
            }

            property JsonObject shortcutsWindow: JsonObject {
                property int horizontalMargin: 24
                property int verticalMargin: 24
            }

            property JsonObject workspaceOverlay: JsonObject {
                property int horizontalMargin: 24
                property int verticalMargin: 24
                property int tileWidth: 200
                property int tileHeight: 130
                property int columns: 3
            }

            property JsonObject weather: JsonObject {
                property string location: ""
                property string units: "metric"

                // "lat,lon" when the place came from the search box, empty
                // when the name was typed by hand. Set, it wins over the
                // name: wttr.in resolves names with its own gazetteer and a
                // name it reads differently is how you end up looking at the
                // weather in a town that merely sounds like yours.
                property string coords: ""
            }

            property JsonObject timeTab: JsonObject {
                // The Time tab's board, as a list of columns, each a list
                // of module ids. A column holding one module is full height;
                // several stack. Unknown names, repeats and empty columns
                // are dropped and any unmentioned module is appended as its
                // own column, so hand-editing this can't empty the board.
                property var layout: [["calendar"], ["analog", "digital"], ["datecard", "countdown"]]

                // Modules left out of the board. Hiding one hands its space
                // to the rest rather than leaving a gap; if it was alone in
                // its column, the column goes too.
                property var hiddenModules: []

                // The notes and the photos: listed when shown.
                property var extras: []
                // [{ text, pad }], pad being a colour of Skins.reminderPads.
                property var notes: []
                property string photoFolder: ""
                property int photoSeconds: 15

                // Modules anywhere, any size, instead of in columns; `places`
                // is tabs/time/freeplace.js's list. `layout` is kept meanwhile.
                property bool free: false
                property var places: []
            }

            property JsonObject displays: JsonObject {
                // The layout the display manager last had confirmed, one
                // entry per output: { output, disabled, mode, position,
                // scale }. Hyprland's own copy lives in
                // config/monitors-generated.lua; this one is so the shell
                // still knows what was wanted after a restart, which is
                // when that file's "don't disable the last screen" guard
                // can't help — at login the external monitor often isn't
                // enumerated yet.
                property var layout: []
            }

            property JsonObject media: JsonObject {
                // MilkDrop background for the media tab — see
                // services/Visualizer.qml for why it has to be a separate
                // window. Needs the `lactea` engine on PATH; with it
                // missing, the command fails, no window appears and the
                // tab quietly keeps its gradient.
                property bool visualizer: true
                // The command is assembled from these rather than stored
                // whole, because the visualiser menu edits parts of it —
                // and the engine has no way to be told anything after it
                // starts except through its keyboard shortcuts, so a
                // change of mode or a jump to a named preset means
                // relaunching it with a different command line.
                property string visualizerBin: "lactea"
                property string presetDir: "~/.local/share/milkdrop/presets"
                property string textureDir: "~/.local/share/milkdrop/textures"
                // Matched against window titles, case-insensitively.
                property string visualizerMatch: "lactea"

                // "interval" (every visualizerInterval seconds), "track"
                // (one preset per song), or "locked" (stay on this one).
                property string visualizerMode: "interval"
                property int visualizerInterval: 30
                // Preset paths, relative to presetDir and without the
                // .milk — exactly how the engine's own window title spells
                // them, so the two never need translating between.
                property var visualizerFavourites: []

                // How dark the veil over the media tab's background is, so
                // the player's text survives a bright preset. 0 turns it
                // off entirely; much past 0.5 and the visualiser may as
                // well not be running.
                property real scrim: 0.35

                // Which seek bar is drawn — the file names under
                // modules/infoPanel/tabs/media/seekbar/, minus "Track".
                // "retro-aero" and the other "retro-" ones are the bars of
                // the 2000s, "nyan" is the cat; the
                // other sprite packs are "nyan-apple", "nyan-aurora",
                // "nyan-bw", "nyan-disco" and "nyan-lovely".
                property string seekbar: "retro-aero"
                // Whether the retro bars take the cover's colour or keep
                // the one they had.
                property bool seekbarTint: true

                // Which player skin the media tab wears: "default" is the
                // cover-and-controls card this shell grew up with,
                // the rest ("headspace", "cerulean", "half-life-2", "goo",
                // "nfs", "optik", "nature") are WMP ones. A skin owns the whole tab, so
                // most of the other settings here only mean anything under
                // "default".
                property string skin: "default"

                // What Headspace shows in the head's screen: "info" (cover
                // and track) or "spectrum" (the green bars). The nose
                // flips it.
                property string headspaceScreen: "info"

                // A skin's equaliser and playlist, left as they were last
                // time: Headspace's drawers, Half-Life 2's windows.
                property bool skinEqualizer: false
                property bool skinPlaylist: false

                // Cerulean, Optik and Nature have one place for both: "",
                // "equalizer" or "playlist".
                property string skinPane: ""
                // What's on the screen of the skins that have one:
                // "spectrum", "cover" or, in Cerulean and Optik, "iris".
                property string skinScreen: "spectrum"

                // Need for Speed's paint, 1 to 7; 0 takes whichever goes
                // with the cover.
                property int nfsColor: 0
                // Goo's small version.
                property bool gooSmall: false

                // Half-Life 2: the cover in place of the logo.
                property bool halfLifeCover: false

                // "ring", "bars", or "none" — the Cava spectrum that used to
                // wrap the artwork and wash over the background.
                property string spectrum: "none"
            }

            // Computer-wide, see services/Equalizer.qml. Gains in dB: the
            // preamp goes to 24 either way, the bands (31 Hz to 16 kHz, an
            // octave apart) to 15.
            property JsonObject equalizer: JsonObject {
                property bool enabled: false
                property real preamp: 0
                property var bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
                property real bass: 0
                property real treble: 0
            }

            property JsonObject panel: JsonObject {
                // How much of the wallpaper a panel's glass covers, 0..1,
                // and how much a card sitting inside one adds on top. They
                // multiply, so the card's is deliberately small — see
                // Aero.qml. Lower both to see more wallpaper.
                // Tuned so a card over a panel leaves about as much of the
                // backdrop showing as the bar does on its own: the bar sits
                // at 0.55, i.e. 45% through, and (1-0.47)(1-0.15) is 0.45.
                // Panels looked opaque next to the bar because these two
                // multiply and nothing accounted for that.
                property real glassOpacity: 0.47
                property real cardOpacity: 0.15
            }

            // Which art each skinnable widget wears. The names are the
            // directory names under assets/icons/<widget>/ — see Skins.qml,
            // which falls back to the first entry if one of these doesn't
            // match anything on disk.
            property JsonObject skins: JsonObject {
                property string analogClock: "date-v6"
                property string dateCard: "flower"
                property string digitalClock: "dseg7"

                // The bar's: "text", or either of the digital ones.
                property string barClock: "text"

                // Its LED's colour: "green", "wallpaper" or "contrast".
                property string barClockColor: "green"
                property string calendarPanel: "date-v6"
                property string nfsGauge: "stock"
                property string dashboard: "classic"

                // "lucide" (monochrome, tinted to the theme) or "oxygen"
                // (KDE 4's glossy set, hue-rotated to the theme).
                property string iconSet: "windows"
                property string countdownSheet: "blue"

                // "gadget": calculator, converters, IP and clipboard dressed
                // as their Windows 7 gadgets. "plain": the shell's own look.
                property string tools: "gadget"

                // Same two for the volume row, which is switched from the
                // control panel itself, next to the mixer.
                property string volume: "gadget"

                // Which sticky pad the reminders section is written on.
                property string reminderPad: "yellow"
            }

            property JsonObject countdown: JsonObject {
                property string label: "Año nuevo"
                // ISO yyyy-MM-dd. Stored as a string rather than a date
                // because JsonAdapter round-trips dates through the C locale.
                property string target: "2027-01-01"
            }

            property JsonObject pomodoro: JsonObject {
                // The default cycle the user asked for: four 25-minute work
                // blocks, a 5-minute break between them and a 15-minute one
                // after the last. All four are editable from the tool
                // itself, which is why they live here and not as constants.
                property int workMinutes: 25
                property int shortBreakMinutes: 5
                property int longBreakMinutes: 15
                property int blocks: 4

                // What rings when a block ends, a file under
                // /usr/share/sounds; empty is silence.
                property string sound: "freedesktop/stereo/alarm-clock-elapsed.oga"

                // Live state, not preferences — kept here anyway so a hot
                // reload (which recreates every singleton) doesn't throw a
                // running timer away. `deadline` is absolute epoch ms, so
                // what comes back after the reload is still correct rather
                // than restarted; see services/Pomodoro.qml.
                property int phaseIndex: 0
                property double deadline: 0
                property double pausedRemaining: 0
            }

            // The Windows 7 sounds; `off` lists the ones not to play, see
            // services/Sounds.qml.
            property JsonObject sounds: JsonObject {
                property bool enabled: true
                property real volume: 0.7
                property var off: ["volume"]
            }

            // See-through percentage of kitty's windows.
            property JsonObject terminal: JsonObject {
                property int transparency: 25
            }

            // Where the YouTube transcripts go; empty is a folder of their own
            // in Documents.
            property JsonObject transcripts: JsonObject {
                property string folder: ""
            }

            // Club Penguin Journey's mine: the area as slurp gives it, and
            // seconds. services/Mining.qml.
            property JsonObject mining: JsonObject {
                property string area: ""
                property int walk: 9
                property int mine: 60
                property int jitter: 5
            }

            // The drawing tablet; services/Tablet.qml says what each holds.
            property JsonObject tablet: JsonObject {
                property var map: ({})
                property var buttons: []
                property var profiles: []
                property var device: null
            }

            // Minutes without anyone there, 0 for never. See services/Idle.qml.
            property JsonObject idle: JsonObject {
                property int screenOff: 0
                property int screenOffBattery: 0
                property int lock: 0
                property int lockBattery: 0
                property int suspend: 0
                property int suspendBattery: 0
                property bool respectVideo: true
                property bool lockOnSleep: false
            }

            property JsonObject superProductivity: JsonObject {
                // Super Productivity's local-file-sync target, written live
                // by the app: whatever folder the user set as its sync
                // folder, plus /sync-data.json. A folder works here too —
                // the newest *.json in it is used.
                property string syncPath: "~/Documentos/Tasks/sync-data.json"

                // Fallback when that file isn't there: SP's automatic
                // backups, which exist on any install but are only written
                // on app events, so they run hours stale.
                property string backupFolder: "~/.config/superProductivity/backups"
            }

            property JsonObject wallpaper: JsonObject {
                // Size of the panel on the wallpaper tab, as its edges were
                // dragged.
                property int panelWidth: 960
                property int panelHeight: 560

                // Whether general.wallpaperDir is shown as a slideshow, or
                // the wallpaper stays the one that was picked.
                property bool slideshow: true

                // The subfolder it stays in, relative to wallpaperDir; ""
                // goes through all of them.
                property string rotateFolder: ""

                // Seconds between automatic wallpaper changes.
                property int rotateSeconds: 10

                // How many of those changes go by between re-themes. 1 is
                // "every one of them", which is what it is set to — the
                // cost is that matugen rewrites every app's colours and
                // makes Hyprland reload its config each time. Raise this
                // if that churn ever shows.
                property int recolorEvery: 1
            }

            property JsonObject network: JsonObject {
                // How often /proc/net/dev is differenced for the usage
                // meter. Below ~500ms the numbers jitter more than they
                // inform, since a single TCP burst lands inside one window.
                property int sampleIntervalMs: 1000

                // Width of the rolling graph, in samples — at the default
                // interval this is the last minute.
                property int historySamples: 60
            }

            property JsonObject general: JsonObject {
                property string wallpaperDir: "~/Pictures/Wallpapers"
                property string profilePicture: "~/.config/shared-assets/pfps/default.png"

                // Which Account User Picture frame goes around it, by the
                // name in assets/icons/frames/frames.json. "none" leaves the
                // photo as a plain square.
                property string profileFrame: "glass"
                property string terminal: "kitty"

                // What a workspace nobody has toggled with SUPER + G uses:
                // "scrolling" (carousel) or "dwindle" (mosaic). Hyprland
                // reads this key itself, in hypr/config/layouts.lua.
                property string workspaceLayout: "scrolling"

                // "es" or "en" — see Strings.qml. An unknown value falls
                // back to English rather than showing raw keys.
                property string language: "es"
            }
        }
    }
}
