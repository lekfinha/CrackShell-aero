pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

import qs.config

// Visualizer
// ----------
// The MilkDrop background for the media tab.
//
// A .milk file is not a picture or a video — it is a set of equations that
// needs an engine to run them. Nothing can render one inside a QML scene
// directly, and Wayland won't let a foreign window be embedded in one
// either. So the engine runs as its own window, parked on a hidden
// workspace with `render_unfocused` so it keeps producing frames, and the
// media tab captures that window with ScreencopyView — the same mechanism
// the workspace switcher already uses for its thumbnails. The Hyprland
// rule is in config/hypr/config/rules.lua, and the `silent` on its
// workspace matters: without it, starting the engine pulls the special
// workspace into view and a 960x540 window of blobs lands on top of
// whatever you were doing.
//
// The engine is lactea (MilkDrop 2/3 and projectM compatible, and it
// captures "what you hear" from PipeWire's default sink monitor, so it
// reacts to whatever is playing — a browser tab included). The presets are
// the 14,536 in ~/.local/share/milkdrop. If the engine isn't installed the
// command simply fails, no window ever appears, `available` stays false and
// the tab keeps its gradient — which is also what `media.visualizer: false`
// gets you deliberately.
//
// Talking to it
// -------------
// lactea has no socket and no IPC. The two ways to say anything to it are
// its keyboard shortcuts and its command line, so that is what this uses:
//
//   next / previous / shuffle  send N / P / R to the window (instant)
//   everything else            relaunch with a different command line
//
// and the one way it says anything back is its window title, which carries
// the running preset and its position in the list. Reading the title is why
// `presetPath` exists at all; there is nothing else to read.
Singleton {
    id: root

    // `?? false` because config.json is read asynchronously, so this is
    // undefined for the first moments of a session and a bool property
    // won't take that.
    readonly property bool enabled: Settings.media.visualizer ?? false
    readonly property string windowMatch: Settings.media.visualizerMatch ?? ""

    // Scanned out of the workspaces rather than a global list, because
    // that's the toplevel API this shell already relies on. The engine
    // lives on a hidden workspace, which is still a workspace.
    readonly property var toplevel: {
        if (!root.enabled || root.windowMatch.length === 0)
            return null;

        const needle = root.windowMatch.toLowerCase();
        const workspaces = Hyprland.workspaces?.values ?? [];
        for (const ws of workspaces) {
            // A workspace can be mid-construction and have no toplevel
            // model yet. Reaching through it then throws, and a throw in
            // here doesn't stay here: it propagates into every binding
            // that read this one, so `available` and the tab's
            // ScreencopyView both got undefined instead of false/null.
            for (const t of ws.toplevels?.values ?? []) {
                if ((t.title ?? "").toLowerCase().includes(needle))
                    return t;
            }
        }
        return null;
    }

    // What ScreencopyView wants is the *Wayland* toplevel, not Hyprland's:
    // it captures a wl_surface and has no idea what a Hyprland window is,
    // so handing it the Hyprland object assigns undefined and captures
    // nothing. HyprlandBackend.thumbnailSourceFor does the same hop for the
    // workspace thumbnails. It can be null for a moment after a window
    // appears, while the two halves are still being paired up.
    readonly property var captureSource: root.toplevel?.wayland ?? null

    readonly property bool available: root.captureSource !== null

    // --- what the title says -----------------------------------------------
    //
    //   lactea | cream/Fractal/Lattice/EoS - skylight a3 [projectM] [2745/14540] | audio: ok -7 dB [pw] | 59 fps
    //
    // The preset's own name may contain brackets and spaces (plenty do), so
    // this anchors on the two trailing bracketed fields rather than trying
    // to find where the name ends.
    readonly property var _titleParts: {
        const title = root.toplevel?.title ?? "";
        const field = title.split(" | ")[1] ?? "";
        return /^(.*) \[[^\]]+\] \[(\d+)\/(\d+)\]$/.exec(field);
    }

    // Path relative to presetDir, without the .milk — the same spelling the
    // favourites list and `--preset` use, so nothing has to be translated.
    readonly property string presetPath: root._titleParts ? root._titleParts[1] : ""
    readonly property int presetIndex: root._titleParts ? Number(root._titleParts[2]) : 0
    readonly property int presetCount: root._titleParts ? Number(root._titleParts[3]) : 0

    // Just the file name, for somewhere too narrow for the folders.
    readonly property string presetName: {
        const cut = root.presetPath.lastIndexOf("/");
        return cut < 0 ? root.presetPath : root.presetPath.slice(cut + 1);
    }

    // --- favourites ---------------------------------------------------------
    //
    // Copied by index rather than with Array.from or a spread: a JsonAdapter
    // list is list-like but not an Array, and Array.isArray says so.
    readonly property var favourites: {
        const out = [];
        const stored = Settings.media.visualizerFavourites;
        for (let i = 0; i < (stored?.length ?? 0); i++)
            out.push(stored[i]);
        return out;
    }

    function isFavourite(path) {
        return root.favourites.indexOf(path) >= 0;
    }

    function toggleFavourite(path) {
        if (!path)
            return;
        const next = root.favourites;
        const at = next.indexOf(path);
        if (at >= 0)
            next.splice(at, 1);
        else
            next.push(path);
        Settings.media.visualizerFavourites = next;
    }

    // --- driving it ---------------------------------------------------------

    function _key(key) {
        if (!root.available)
            return;
        // The window is on a hidden workspace and never focused, so the key
        // has to be addressed to it rather than typed at whatever has focus.
        Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.send_shortcut({ mods = "", key = "' + key + '", window = "class:' + Settings.media.visualizerBin + '" })']);
    }

    function next() {
        root._key("n");
    }
    function previous() {
        root._key("p");
    }
    function shuffle() {
        root._key("r");
    }

    // Seconds between automatic changes. "track" and "locked" both mean the
    // engine never advances on its own — the difference is that in "track"
    // mode this service sends it an N when the song changes.
    // The `??`s are not decoration: config.json loads asynchronously, and a
    // launch that happens before it lands would otherwise read the mode as
    // undefined, fall through to 0 and start an engine that never advances.
    readonly property string mode: Settings.media.visualizerMode ?? "interval"
    readonly property int duration: root.mode === "interval" ? Math.max(1, Settings.media.visualizerInterval ?? 30) : 0

    // Paths come out of config.json with a leading ~, which is a shell
    // thing, not a filesystem one. These are passed as argv — no shell to
    // expand it — and a preset name routinely contains spaces and brackets,
    // which is exactly why they're passed as argv and not as a string.
    function _path(p) {
        return p.startsWith("~/") ? Quickshell.env("HOME") + p.slice(1) : p;
    }

    // The engine renders at a fixed size and everything downstream just
    // scales that picture, so the aspect has to be the screen's or the
    // full-screen view letterboxes — 21:9 and a 4:3 projector both showed
    // bars. Width is held at 960 and the height follows the monitor.
    readonly property string renderSize: {
        const screen = Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
        if (!screen || !screen.width || !screen.height)
            return "960x540";
        const height = Math.round(960 * screen.height / screen.width / 2) * 2;
        return "960x" + Math.max(240, height);
    }

    // What shape the engine is rendering, so a view can crop to fill its
    // own box instead of letterboxing inside it.
    readonly property real aspect: {
        const parts = root.renderSize.split("x");
        const w = Number(parts[0]);
        const h = Number(parts[1]);
        return h > 0 ? w / h : 16 / 9;
    }

    function args(firstPreset) {
        const out = [Settings.media.visualizerBin, "--dir", root._path(Settings.media.presetDir), "--texture-dir", root._path(Settings.media.textureDir), "--shuffle", "--size", root.renderSize, "--duration", String(root.duration)];
        if (firstPreset)
            out.push("--preset", root._path(Settings.media.presetDir) + "/" + firstPreset + ".milk");
        return out;
    }

    // Guards against spawning a swarm. A launch isn't visible for a second
    // or two — the process has to start, open a surface and be mapped onto
    // the hidden workspace — so `available` is still false on the next
    // couple of ticks, and without this each one would start another engine.
    // It doubles as the backoff for an engine that isn't installed: the
    // command fails instantly, forever, and this keeps that to one attempt
    // every ten seconds instead of one every two. Ten and not thirty
    // because this is also how long the card stays black when a restart
    // for a new preset doesn't come back up.
    property double lastLaunch: 0
    readonly property int relaunchCooldown: 10000

    // Nothing playing, nothing to visualise: an engine rendering a hidden
    // window to nobody is the most expensive idle thing this shell could
    // do. The grace period is so a track change or a short pause doesn't
    // cost the second of black that starting it back up does.
    // Set by the media tab: true only while the thing that shows this is
    // actually on screen. An engine rendering for a panel nobody has
    // open costs a third of a core here, and the shell costs another
    // quarter capturing it.
    property bool tabVisible: false

    readonly property bool shouldRun: root.enabled && root.tabVisible && Media.anyPlaying

    function stop() {
        Quickshell.execDetached(["pkill", "-x", Settings.media.visualizerBin]);
    }

    // When music last stopped. The tick below, not a signal, is what acts
    // on it: an engine left running from a previous session (or from
    // before this gate existed) has to be noticed too, and nothing
    // signals that.
    property double quietSince: 0
    readonly property int quietGrace: 20000

    onShouldRunChanged: {
        if (root.shouldRun)
            root.launch();
        else
            root.quietSince = Date.now();
    }

    function launch() {
        if (!root.shouldRun || root.available)
            return;

        const now = Date.now();
        if (now - root.lastLaunch < root.relaunchCooldown)
            return;

        root.lastLaunch = now;
        Quickshell.execDetached(root.args(""));
    }

    // Everything the command line carries and the keyboard doesn't: the
    // interval, and starting on a chosen preset. Kills the running engine
    // first, which costs a second of black in the card — there is no other
    // way to tell lactea either of these things once it is up.
    function restart(firstPreset) {
        if (!root.enabled)
            return;
        root.lastLaunch = Date.now();
        // One shell, only for the pkill: `exec "$@"` hands the arguments
        // straight through, so the preset name keeps its spaces and
        // brackets instead of being re-split by the shell.
        //
        // -x on the name, not -f on the command line: an engine started by
        // hand comes up as /usr/bin/lactea, which a pattern anchored to the
        // bare name never matched — so that one survived every restart and
        // sat there rendering next to the new one. Two engines on the same
        // GPU is exactly as smooth as it sounds.
        const bin = Settings.media.visualizerBin;
        Quickshell.execDetached(["sh", "-c", 'pkill -x "' + bin + '" >/dev/null 2>&1; exec "$@"', "sh"].concat(root.args(firstPreset)));
    }

    function showPreset(path) {
        root.restart(path);
    }

    // Re-reads the mode out of config and applies it. Changing the interval
    // or leaving "interval" mode both change --duration, which only the
    // command line sets.
    function applyMode() {
        if (root.available)
            root.restart(root.presetPath);
        else
            root.launch();
    }

    // "track" mode: one preset per song. Watches the title rather than
    // playback state, so a pause and resume doesn't count as a new song.
    Connections {
        target: Media
        enabled: root.enabled && root.mode === "track"
        function onTitleChanged() {
            root.next();
        }
    }

    // Hyprland doesn't volunteer toplevel changes, so a window appearing on
    // the hidden workspace is only noticed when something asks. Nor does it
    // volunteer title changes, which is how the running preset is read — so
    // this tick is also what keeps `presetPath` current.
    Timer {
        running: root.enabled
        interval: 2000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            Hyprland.refreshToplevels();

            if (root.shouldRun) {
                // Reset the clock while music plays, or the next silence
                // starts out already past the grace period and kills the
                // engine on the spot.
                root.quietSince = 0;
                root.launch();
                return;
            }

            if (root.quietSince === 0)
                root.quietSince = Date.now();
            if (root.available && Date.now() - root.quietSince > root.quietGrace)
                root.stop();
        }
    }
}
