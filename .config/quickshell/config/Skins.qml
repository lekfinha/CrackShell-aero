pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Skins
// -----
// Which art each skinnable widget wears, and where that art lives.
//
// Every skin is a directory of identically-named files under
// assets/icons/<widget>/<skin>/, so a widget never branches on the skin name
// — it just points its Images at `<widget>Dir` and the art swaps underneath.
// Adding a skin means dropping in a directory and adding its name to the
// list below; nothing else changes.
//
// The lists are the source of truth for what exists, and `_pick` falls back
// to the first entry when config.json names a skin that isn't on disk. That
// matters because these names are hand-edited: a typo should cost the
// default look, not a panel full of missing-image boxes.
Singleton {
    id: root

    // Art that belongs to others isn't in the repo: assets.py fetches it part
    // by part, or a pack brings all of it. Whichever did writes down in
    // parts.json what is complete. A missing part falls back to Oxygen's icons
    // and sounds or to something drawn in code, and the lists below offer only
    // what is there.
    FileView {
        id: partsFile

        path: Quickshell.shellDir + "/assets/parts.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    readonly property var _parts: {
        try {
            return JSON.parse(partsFile.text()).parts;
        } catch (e) {
            return [];
        }
    }

    function has(part) {
        return root._parts.indexOf(part) >= 0;
    }

    // Those of `names` whose art is there; `plain`, the drawn one, if none is.
    function _installed(names, prefix, plain) {
        const found = names.filter(name => root.has(prefix + name));
        return found.length > 0 ? found : [plain];
    }

    // The player's skin and seek bar: the setting, if its art is there.
    readonly property string mediaSkin: root.has(Settings.media.skin ?? "") ? Settings.media.skin : "default"
    readonly property string seekbar: {
        const wanted = Settings.media.seekbar ?? "";
        return !/^nyan(-|$)/.test(wanted) || root.hasNyan(wanted) ? wanted : "retro-aero";
    }

    // "nyan-auto" picks among all of them.
    function hasNyan(bar) {
        const cats = ["classic", "apple", "aurora", "bw", "disco", "lovely"];
        return bar === "nyan-auto" ? cats.every(cat => root.has("nyan/" + cat)) : root.has("nyan/" + (bar === "nyan" ? "classic" : bar.slice(5)));
    }

    readonly property bool gadgetTools: root.has("gadgets") && Settings.skins.tools !== "plain"
    readonly property bool gadgetVolume: root.has("gadgets") && Settings.skins.volume !== "plain"

    readonly property string assets: "file://" + Quickshell.shellDir + "/assets/icons/"

    // Ripped from Windows 7 desktop gadgets — see the commit that added
    // assets/icons/{clock,datecard,countdown,flipclock} for which gadget
    // each one came from.
    readonly property var analogClocks: _installed(["date-v6", "aero-sky", "aero-pink", "aero-purple"], "clock/", "plain")
    readonly property var dateCards: _installed(["flower", "tartan", "grass", "sweet", "japanese", "arabic", "aero-sky", "aero-pink", "aero-purple", "pad-sky", "pad-glass", "pad-blue", "pad-aurora", "pad-green", "pad-amber", "pad-orange", "pad-red", "pad-pink", "pad-graphite", "pad-metal"], "datecard/", "plain")
    // Only the month grid's backdrop is skinned, not its arrows: those are
    // small glass buttons that read on any of these, and zcalendar's set has
    // no pressed state to match the three ours expects. "chileno" is the
    // exception: a whole calendar of its own (time/ChileCalendar.qml).
    readonly property var calendarPanels: root.has("calendar") ? ["date-v6", "aurora-green", "aurora-night", "chileno"] : ["plain", "chileno"]
    // The mod's eleven, plus two of its spare backing plates — it ships
    // those as drop-in fills rather than whole skins, so each pairs with
    // the stock dial and needles.
    readonly property var nfsGauges: _installed(["stock", "sonic", "apex", "warp", "vision", "boost", "double-clutch", "brakestand", "hairpin", "glint", "slipstream", "carbon", "blackout"], "nfsgauge/", "plain")
    readonly property var dashboards: (root.has("gauges") ? ["classic"] : ["plain"]).concat(root.nfsGauges[0] === "plain" ? [] : ["nfs"])
    readonly property var countdownSheets: root.has("countdown") ? ["black", "blue", "brown", "green", "grey", "orange", "red", "yellow"] : ["plain"]
    // Sticky pads ripped from the Long Notes gadget (win7gadgets.com): a
    // stack of paper sheets with a curled bottom edge and a cast shadow,
    // at 328x295 — near enough the reminders section's own size that the
    // 9-slice barely stretches it.
    readonly property var reminderPads: ["yellow", "blue", "green", "pink", "purple", "white"]

    // Not a directory of art like the others: "dseg7" is drawn with a font
    // and "flip-down" with bitmaps, so this one does pick a component rather
    // than a path. Kept here anyway so there's one place to read the current
    // look of the Time tab off.
    readonly property var digitalClocks: root.has("flipclock") ? ["dseg7", "flip-down"] : ["dseg7"]

    // Account User Picture frames, ripped from tekwiz's set: 190x190 glass
    // surrounds with a hole in the middle for the photo.
    //
    // The one skin list here that is NOT hardcoded, because each frame's
    // hole is somewhere different — from 120x120 inset by 35 to 146x137
    // inset by 22. One rect for all of them is what made the photo spill
    // out of the frame the first time this was tried. import.py measures
    // every frame and writes assets/icons/frames/frames.json; this reads it,
    // so dropping in a new frame and re-running the script is the whole
    // process.
    FileView {
        id: framesFile

        path: Quickshell.shellDir + "/assets/icons/frames/frames.json"
        watchChanges: true
        onFileChanged: reload()
    }

    readonly property var _frames: {
        try {
            return JSON.parse(framesFile.text());
        } catch (e) {
            return {
                canvas: 190,
                frames: {}
            };
        }
    }

    // The side of the square the measurements are in. A widget drawing at
    // any other size scales everything by its own size over this.
    readonly property int frameCanvas: root._frames.canvas ?? 190

    // "none" first so the picker can offer going back to an unframed photo.
    readonly property var profileFrames: root.has("frames") ? ["none"].concat(Object.keys(root._frames.frames ?? ({}))) : ["none", "crackshell"]

    // Without tekwiz's set, the one drawn for this project stands in.
    readonly property string profileFrame: profileFrames.includes(Settings.general.profileFrame) ? Settings.general.profileFrame : "crackshell"

    // { x, y, w, h } in canvas units, or null for "none" / an unknown name.
    function frameWindow(name) {
        return (root._frames.frames ?? ({}))[name] ?? null;
    }

    function _pick(list, want) {
        return list.indexOf(want) >= 0 ? want : list[0];
    }

    readonly property string analogClock: _pick(analogClocks, Settings.skins.analogClock)
    readonly property string dateCard: _pick(dateCards, Settings.skins.dateCard)
    readonly property var barClocks: ["text", ...digitalClocks]
    readonly property string barClock: _pick(barClocks, Settings.skins.barClock)
    readonly property string digitalClock: _pick(digitalClocks, Settings.skins.digitalClock)
    readonly property string calendarPanel: _pick(calendarPanels, Settings.skins.calendarPanel)
    readonly property string dashboard: _pick(dashboards, Settings.skins.dashboard)
    readonly property string nfsGauge: _pick(nfsGauges, Settings.skins.nfsGauge)
    readonly property string countdownSheet: _pick(countdownSheets, Settings.skins.countdownSheet)
    readonly property string reminderPad: _pick(reminderPads, Settings.skins.reminderPad)

    readonly property string analogClockDir: assets + "clock/" + analogClock + "/"
    readonly property string dateCardDir: assets + "datecard/" + dateCard + "/"
    readonly property string flipClockDir: assets + "flipclock/"
    readonly property string nfsGaugeDir: assets + "nfsgauge/" + nfsGauge + "/"
    readonly property string nfsGaugeDigitsDir: assets + "nfsgauge/digits/"
    readonly property string calendarPanelSource: assets + "calendar/panels/" + calendarPanel + ".png"
    readonly property string countdownSheetSource: assets + "countdown/" + countdownSheet + ".png"

    // Ink, not art. Every pad is pale, so the reminders section can't use
    // the theme's on_surface — that's near-white on this wallpaper and
    // vanishes on paper. These are the one place the pad's colours live,
    // so a row, the footer and the empty state can't drift apart.
    readonly property color padInk: "#32302a"
    readonly property color padInkSoft: "#6e6a5e"
    readonly property color padRule: "#1a000000"
    readonly property color padOverdue: "#a3362c"

    // One cycle through every dashboard there is: the Win7 gadget's pair of
    // dials first, then each NFS skin in turn, then back to the start.
    // Clicking the dashboard used to flip between the two dashboards only,
    // which left the thirteen gauge skins reachable just by hand-editing.
    function cycleDashboard() {
        if (root.dashboards.length < 2)
            return;
        if (root.dashboard !== "nfs") {
            Settings.skins.dashboard = "nfs";
            Settings.skins.nfsGauge = root.nfsGauges[0];
            return;
        }

        const next = root.nfsGauges.indexOf(root.nfsGauge) + 1;
        if (next < root.nfsGauges.length)
            Settings.skins.nfsGauge = root.nfsGauges[next];
        else
            Settings.skins.dashboard = root.dashboards[0];
    }

    // Advances one skin and writes it back, which persists it: Settings is
    // backed by a FileView whose onAdapterUpdated saves config.json.
    function cycle(widget) {
        const lists = {
            analogClock: analogClocks,
            dateCard: dateCards,
            digitalClock: digitalClocks,
            calendarPanel: calendarPanels,
            nfsGauge: nfsGauges,
            dashboard: dashboards,
            countdownSheet: countdownSheets,
            reminderPad: reminderPads
        };
        const list = lists[widget];
        if (!list)
            return;

        const next = list[(list.indexOf(root[widget]) + 1) % list.length];
        Settings.skins[widget] = next;
    }
}
