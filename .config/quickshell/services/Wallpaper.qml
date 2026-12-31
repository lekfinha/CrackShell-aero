pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// No UI — scans the configured wallpaper directory and exposes the current
// wallpaper (sourced from Colors.qml/matugen). Applying a new one shells
// out to scripts/apply-wallpaper.sh; matugen regen + hyprpaper happen
// there, not here — this singleton just triggers it and gets out of the
// way. Colors.qml's own FileView watch picks up the resulting colors.json
// change on its own, so no signal/callback is needed from applyWallpaper().
Singleton {
    id: root

    readonly property string directory: Settings.general.wallpaperDir.replace("~", Quickshell.env("HOME"))
    readonly property string scriptPath: "~/.local/share/scripts/bg_carousel/bg_carousel.sh".replace("~", Quickshell.env("HOME"))
    readonly property string currentWallpaper: Colors.wallpaper

    // Plain absolute paths, no "file://" prefix — kept consistent with
    // whatever Colors.wallpaper contains so equality checks (selection vs
    // current) just work. Views that need to render these (WallpaperGrid)
    // are responsible for prefixing "file://" themselves for Image.source.
    property var wallpapers: []
    readonly property int count: wallpapers.length

    // Strips `directory` (+ the separating slash) off an absolute path,
    // leaving whatever subfolder structure is underneath it — e.g.
    // "/home/user/Pictures/Wallpapers/nature/lake.png" becomes
    // "nature/lake.png". This is the single source of truth for the
    // "relative path" concept so the label under each thumbnail and the
    // search filter both agree on what a wallpaper's display name is,
    // rather than each re-deriving it (and potentially disagreeing) from
    // the raw absolute path.
    function relativePath(absolutePath) {
        if (!absolutePath)
            return "";
        let rel = absolutePath;
        if (rel.startsWith(root.directory))
            rel = rel.substring(root.directory.length);
        return rel.replace(/^\/+/, "");
    }

    Component.onCompleted: refresh()
    onDirectoryChanged: refresh()

    // FolderListModel turned out to be the wrong tool here — it's meant to
    // be read by a view's delegate (model.fileURL inside a GridView
    // delegate), not flattened into a plain JS array via get(index, role);
    // that method isn't actually part of its API, which is why it silently
    // returned undefined instead of erroring. Shelling out to `find`
    // sidesteps that entirely. No live fs-watching this way, but there's
    // already a manual refresh() hookup from the UI's "Refresh" button, so
    // nothing is lost.
    function refresh() {
        // Built here: a bound command still names the old folder while the
        // change of folder is being announced.
        scanProcess.exec(["find", root.directory, "-type", "f", "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.webp", "-o", "-iname", "*.bmp", ")"]);
    }

    Process {
        id: scanProcess
        // No -maxdepth: recurses into subfolders so wallpapers can be
        // organized into e.g. nature/, abstract/, etc. and still show up
        // here. Still passed as discrete argv entries (no shell in
        // between), so no quoting/escaping to worry about even with spaces
        // in folder names — "(" / "-o" / ")" are just literal tokens find
        // understands.

        stdout: StdioCollector {
            onStreamFinished: {
                root.wallpapers = text.split("\n").map(line => line.trim()).filter(line => line.length > 0).sort();
            }
        }
    }

    function openFolder(relative) {
        Quickshell.execDetached(["xdg-open", root.directory + "/" + (relative ?? "")]);
    }

    // One picture that stays, or a folder to go through. Asked for from here
    // because the popup with the buttons is gone by the time it's answered.
    function pickImage() {
        pick.folder = false;
        pick.exec(["zenity", "--file-selection", "--title=" + Strings.tr("wall.pickImage"), "--filename=" + root.currentWallpaper, "--file-filter=*.png *.jpg *.jpeg *.webp *.bmp"]);
    }

    function pickFolder() {
        pick.folder = true;
        pick.exec(["zenity", "--file-selection", "--directory", "--title=" + Strings.tr("wall.pickFolder"), "--filename=" + root.directory + "/"]);
    }

    function picked(path, folder) {
        if (!path)
            return;
        Settings.wallpaper.slideshow = folder;
        if (!folder)
            root.applyWallpaper(path);
        else if (path.startsWith(root.directory.replace(/\/+$/, "") + "/"))
            // One of ours: the others stay in reach.
            root.rotateIn(root.relativePath(path));
        else {
            Settings.wallpaper.rotateFolder = "";
            Settings.general.wallpaperDir = path;
        }
    }

    // What the slideshow goes through. A folder that is gone means all of them.
    readonly property var rotation: {
        const folder = Settings.wallpaper.rotateFolder;
        const inside = folder ? root.wallpapers.filter(path => root.relativePath(path).startsWith(folder + "/")) : [];
        return inside.length > 0 ? inside : root.wallpapers;
    }

    // Starts the slideshow in a folder ("" for everything), with a picture of
    // it right away.
    function rotateIn(folder) {
        Settings.wallpaper.rotateFolder = folder;
        Settings.wallpaper.slideshow = true;
        rotationTimer.restart();
        root.rotate(true);
    }

    function rotate(recolor) {
        const list = root.rotation;
        if (list.length > 0)
            root.applyWallpaper(list[Math.floor(Math.random() * list.length)], recolor);
    }

    Process {
        id: pick

        property bool folder: false

        stdout: StdioCollector {
            onStreamFinished: root.picked(text.replace(/\n$/, ""), pick.folder)
        }
    }

    // recolor: whether to also re-run matugen for this wallpaper. Defaults
    // to true, so picking one by hand (or the next/prev keybinds) always
    // re-themes — only the automatic rotation below opts out.
    function applyWallpaper(path, recolor) {
        if (!path)
            return;

        const args = ["bash", root.scriptPath, "-w", path, "-d", root.directory];
        if (recolor === false)
            args.push("-n");

        Quickshell.execDetached(args);
    }

    // Random rotation, picking from `rotation`.
    //
    // Only every Nth one re-themes: matugen rewrites every app's colors and,
    // because one of its outputs is a file Hyprland sources, also triggers a
    // full Hyprland config reload. Both ends live in config.json now — the
    // rotation interval and how many changes go by between re-themes — since
    // how much churn that is worth is a matter of taste and of hardware.
    readonly property int recolorEvery: Math.max(1, Settings.wallpaper.recolorEvery ?? 10)
    property int _rotationCount: 0

    Timer {
        id: rotationTimer
        interval: Math.max(1, Settings.wallpaper.rotateSeconds ?? 10) * 1000
        running: root.count > 0 && (Settings.wallpaper.slideshow ?? true)
        repeat: true
        onTriggered: {
            root._rotationCount += 1;
            root.rotate(root._rotationCount % root.recolorEvery === 0);
        }
    }
}
