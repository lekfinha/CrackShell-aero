pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// Displays
// --------
// Monitor topology (read) + monitor configuration (write), plus the
// per-screen bar visibility list that Bar.qml binds its own `visible` to.
//
// Reads via `hyprctl monitors all -j` rather than Quickshell.screens:
// "all" also includes outputs that are currently DISABLED, which is
// exactly what a display GUI needs in order to offer turning one back
// on — Quickshell.screens only ever lists live outputs.
//
// Writes via `hyprctl eval 'hl.monitor({...})'`, NOT `hyprctl keyword
// monitor ...`: this Hyprland build replaces the plain `monitor=` config
// keyword with a Lua config API (hl.monitor/hl.bind/hl.dispatch), and the
// old keyword answers "unknown request". Same reason HyprlandBackend.qml
// already passes Lua strings to Hyprland.dispatch().
Singleton {
    id: root

    property var monitors: []

    readonly property var enabledMonitors: monitors.filter(m => !m.disabled)
    readonly property var disabledMonitors: monitors.filter(m => m.disabled)

    // Live (straight off Hyprland's event stream), so a keybind can act on
    // "the monitor I'm looking at" without waiting for a refresh round-trip.
    readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""

    // Seeded immediately: every preset builds its change list by iterating
    // `monitors`, so acting on an empty list (which is what this is until the
    // first fetch lands) silently drops every output except the named one.
    Component.onCompleted: root.refresh()

    property var _pendingAction: null

    // onDone runs once the fetch has actually landed — callers that act on
    // the topology have to wait for it rather than reading `monitors` in the
    // same tick, since this is a process round-trip.
    function refresh(onDone) {
        if (onDone)
            root._pendingAction = onDone;

        fetchProcess.running = false;
        fetchProcess.running = true;
    }

    Process {
        id: fetchProcess
        command: ["hyprctl", "monitors", "all", "-j"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text);
                } catch (e) {
                    root.monitors = [];
                }

                const action = root._pendingAction;
                root._pendingAction = null;
                if (action)
                    action();
            }
        }
    }

    // Hyprland applies a monitor change asynchronously — refetching in the
    // same tick as the eval reads back the OLD geometry, so every apply
    // schedules the refresh slightly later instead. Long enough to also be
    // past the compositor's own re-apply of the config's monitor rules,
    // which it does ~1s after any topology change.
    Timer {
        id: settleTimer
        interval: 1600
        onTriggered: root.refresh()
    }

    function luaValue(value) {
        if (typeof value === "string")
            return '"' + value + '"';
        if (typeof value === "boolean")
            return value ? "true" : "false";
        return String(value);
    }

    // fields: { output, mode?, position?, scale?, disabled?, mirror?, ... }
    // — the same table hl.monitor() takes in monitors.lua.
    function luaCall(fields) {
        const parts = [];
        for (const key in fields)
            parts.push(key + " = " + root.luaValue(fields[key]));

        return "hl.monitor({ " + parts.join(", ") + " })";
    }

    function apply(fields) {
        root.applyAll([fields]);
    }

    // The full intended layout for every output: the live state as a base,
    // with `changes` merged over it. This — not a readback of what the
    // compositor currently reports — is what gets persisted, because a
    // readback races the compositor re-applying its own config rules and can
    // snapshot the exact moment two outputs overlap.
    function desiredLayout(changes) {
        const byName = {};

        for (const m of root.monitors) {
            byName[m.name] = {
                output: m.name,
                disabled: !!m.disabled,
                mode: root.currentModeValue(m) ?? "preferred",
                position: m.x + "x" + m.y,
                scale: m.scale
            };
        }

        for (const change of changes) {
            const merged = Object.assign({}, byName[change.output] ?? {
                output: change.output
            }, change);

            // In Hyprland the mirror lives in the rule's position slot, so a
            // position inherited from the base would silently cancel it.
            if (merged.mirror)
                delete merged.position;

            byName[change.output] = merged;
        }

        return Object.keys(byName).map(name => byName[name]);
    }

    // Every monitor in one eval rather than one process per monitor:
    // execDetached gives no ordering guarantee, so a multi-monitor change
    // split across several calls can land in an order that briefly puts two
    // outputs at the same position (which is what the "overlapping" flash
    // was), or disables an output before its replacement is up.
    // Last layout we asked for, kept so the watchdog below can tell an
    // intentional state from the compositor drifting back on its own.
    //
    // Seeded from the saved layout rather than starting empty: after a login
    // the watchdog had nothing to compare against, so a layout that survived
    // in Hyprland's generated file could still be lost the moment anything
    // re-enabled an output.
    property var lastApplied: root.savedLayout.length > 0 ? root.savedLayout : null

    // What the user actually confirmed, as opposed to what's on screen right
    // now — a layout under trial hasn't earned a place here yet.
    readonly property var savedLayout: {
        const saved = Settings.displays.layout;
        const out = [];
        if (saved && typeof saved.length === "number")
            for (let i = 0; i < saved.length; i++)
                out.push(saved[i]);
        return out;
    }

    // ---- trial and confirmation -------------------------------------------
    //
    // A display change can leave the screen unusable, and the one thing you
    // can't do with an unusable screen is undo it. So every change made from
    // the manager is a trial: it goes in immediately, and reverts on its own
    // unless it's confirmed. Nothing reaches the saved layout until then.
    readonly property int confirmSeconds: 10

    property var trialPrevious: null
    readonly property bool awaitingConfirm: root.trialPrevious !== null
    property int confirmLeft: 0

    Timer {
        id: confirmTimer
        interval: 1000
        repeat: true
        running: root.awaitingConfirm
        onTriggered: {
            root.confirmLeft -= 1;
            if (root.confirmLeft <= 0)
                root.revertLayout();
        }
    }

    function keepLayout() {
        if (!root.awaitingConfirm)
            return;
        root.trialPrevious = null;
        Settings.displays.layout = root.lastApplied ?? [];
    }

    function revertLayout() {
        if (!root.awaitingConfirm)
            return;
        const previous = root.trialPrevious;
        root.trialPrevious = null;
        if (previous && previous.length > 0)
            root.applyAll(previous, false);
    }

    function applyAll(changes, trial) {
        if (changes.length === 0)
            return;

        const layout = root.desiredLayout(changes);

        // Snapshot before overwriting lastApplied, and only on the first
        // change of a trial — a second tweak while one is already pending
        // should still revert all the way back to what was last confirmed.
        if (trial !== false && !root.awaitingConfirm)
            root.trialPrevious = root.lastApplied ?? root.desiredLayout([]);

        if (trial !== false)
            root.confirmLeft = root.confirmSeconds;

        root.lastApplied = layout;

        const statements = changes.map(root.luaCall);

        // Persisted in the same eval: the compositor re-applies its config's
        // monitor rules shortly after any topology change, so the file has to
        // already say what we want by then — otherwise the change reverts.
        const snippet = root.persistSnippet(layout);
        if (snippet)
            statements.push(snippet);

        Quickshell.execDetached(["hyprctl", "eval", statements.join("\n")]);
        settleTimer.restart();
    }

    // ---- watchdog ---------------------------------------------------------
    //
    // Belt and braces for the layout reverting on its own. The persisted file
    // covers a plain config reload, but a screen can also come back through
    // paths that don't go near it — resume from sleep re-enables DPMS on
    // every output, for one. An output appearing or disappearing changes
    // Quickshell.screens, so that's the signal: when the set of screens moves
    // and the result disagrees with what was last asked for, ask again.
    Connections {
        target: Quickshell

        function onScreensChanged() {
            reassertTimer.restart();
        }
    }

    Timer {
        id: reassertTimer
        interval: 2500 // let the topology finish settling first
        onTriggered: root.refresh(() => root.reassertLayout())
    }

    // The login case, which the generated Lua file can't cover on its own:
    // Hyprland reads that file while the external monitor often isn't
    // enumerated yet, so its "only disable a screen while another is here"
    // guard correctly declines to act, and the laptop panel stays on. By the
    // time everything has settled nothing re-reads the file. This does.
    Timer {
        running: true
        interval: 6000
        onTriggered: root.refresh(() => root.reassertLayout())
    }

    function reassertLayout() {
        if (root.awaitingConfirm)
            return;

        // The confirmed layout is the target, not merely the last thing
        // applied: after an undock rescue those differ, and re-docking
        // should restore what was chosen rather than the rescue.
        const target = root.savedLayout.length > 0 ? root.savedLayout : root.lastApplied;
        if (!target)
            return;

        const present = {};
        for (const m of root.monitors)
            present[m.name] = true;

        const wantedOn = target.filter(m => !m.disabled);
        const wantedOff = target.filter(m => m.disabled);

        // Undocked: nothing the layout wanted on is here any more. Turn the
        // screens it had switched off back on, or this machine is left with
        // no usable display at all — which is the one failure you can't
        // click your way out of. Deliberately not saved: the chosen layout
        // stays on file so plugging the monitor back in restores it.
        if (wantedOn.length > 0 && !wantedOn.some(m => present[m.output])) {
            // Only the ones actually off: undocked with the panel already
            // on there is nothing to do, and re-applying anyway would fire
            // an hyprctl call on every screen change for no reason.
            const rescue = wantedOff.filter(m => {
                const live = root.monitorByName(m.output);
                return live && live.disabled;
            }).map(m => ({
                        output: m.output,
                        disabled: false
                    }));
            if (rescue.length > 0)
                root.applyAll(rescue, false);
            return;
        }

        if (wantedOff.length === 0)
            return;

        // Only while every screen the layout wants ON is actually here —
        // part-way through a dock, re-applying would disable the laptop
        // panel before its replacement is up.
        if (!wantedOn.every(m => present[m.output]))
            return;

        const drifted = target.some(m => {
            const live = root.monitorByName(m.output);
            return live && !!live.disabled !== !!m.disabled;
        });

        if (drifted)
            root.applyAll(target, false);
    }

    // availableModes comes back as e.g. "2560x1080@60.00Hz", usually with
    // several entries per resolution (different refresh rates, plus exact
    // duplicates across DRM modes). Only the highest refresh rate per
    // resolution is kept — the raw list is 30 entries for this ultrawide, of
    // which ~6 are meaningfully different. Returned ready for Dropdown
    // ({ value, label }), with `value` in the "WxH@rate" form hl.monitor
    // wants (no "Hz" suffix), widest first.
    function modesFor(monitor) {
        const best = {};

        for (const mode of (monitor?.availableModes ?? [])) {
            const match = /^(\d+)x(\d+)@([\d.]+)/.exec(mode);
            if (!match)
                continue;

            const resolution = match[1] + "x" + match[2];
            const rate = parseFloat(match[3]);
            if (!best[resolution] || rate > best[resolution].rate)
                best[resolution] = {
                    rate: rate,
                    area: parseInt(match[1], 10) * parseInt(match[2], 10)
                };
        }

        return Object.keys(best).map(resolution => ({
                    value: resolution + "@" + best[resolution].rate,
                    label: resolution + "  ·  " + Math.round(best[resolution].rate) + " Hz",
                    area: best[resolution].area
                })).sort((a, b) => b.area - a.area);
    }

    // The option in modesFor() matching a monitor's CURRENT mode. Matched on
    // resolution alone: hyprctl reports the live refresh rate as e.g. 60.001
    // while the advertised mode says 60.00, so comparing the full string
    // would never match.
    function currentModeValue(monitor) {
        if (!monitor)
            return null;

        const prefix = monitor.width + "x" + monitor.height + "@";
        return (root.modesFor(monitor).find(option => option.value.startsWith(prefix)) ?? {}).value ?? null;
    }

    function monitorByName(name) {
        return root.monitors.find(m => m.name === name) ?? null;
    }

    // ---- single-monitor edits --------------------------------------------

    function setEnabled(name, enabled) {
        if (enabled)
            root.apply({
                output: name,
                disabled: false,
                mode: "preferred",
                position: "auto",
                scale: "auto"
            });
        else
            root.apply({
                output: name,
                disabled: true
            });
    }

    function setMode(name, mode) {
        root.apply({
            output: name,
            mode: mode
        });
    }

    function setScale(name, scale) {
        root.apply({
            output: name,
            scale: scale
        });
    }

    // Hyprland only accepts a scale that divides the mode into whole pixels,
    // so this offers the fractions that actually work rather than a free
    // slider that would get rejected for most values.
    readonly property var scaleOptions: [
        {
            value: "auto",
            label: "Auto"
        },
        {
            value: 1,
            label: "100%"
        },
        {
            value: 1.25,
            label: "125%"
        },
        {
            value: 1.5,
            label: "150%"
        },
        {
            value: 1.75,
            label: "175%"
        },
        {
            value: 2,
            label: "200%"
        }
    ]

    // ---- free placement (drag) -------------------------------------------

    function setPosition(name, x, y) {
        const target = root.monitorByName(name);
        if (!target)
            return;

        root.applyAll([
            root.keepGeometry(target, {
                position: Math.round(x) + "x" + Math.round(y)
            })
        ]);
    }

    // Cleans up a dragged position the way a display arranger is expected to:
    // edges snap flush to a neighbour when they come close, while the offset
    // ALONG that shared edge stays exactly where it was dropped (screens can
    // sit touching but staggered, not only perfectly aligned). Anything still
    // overlapping afterwards gets pushed out along whichever axis it is least
    // buried in, since overlapping outputs make a mess of pointer movement.
    function snapPosition(name, x, y) {
        const target = root.monitorByName(name);
        const others = root.enabledMonitors.filter(m => m.name !== name);
        if (!target || others.length === 0)
            return {
                x: Math.round(x),
                y: Math.round(y)
            };

        const width = target.width / target.scale;
        const height = target.height / target.scale;
        const threshold = 140; // logical px

        let snappedX = x;
        let snappedY = y;
        let bestX = threshold;
        let bestY = threshold;

        for (const other of others) {
            const otherWidth = other.width / other.scale;
            const otherHeight = other.height / other.scale;

            // Flush to its left/right edge, or aligned with either of them.
            for (const candidate of [other.x + otherWidth, other.x - width, other.x, other.x + otherWidth - width]) {
                const distance = Math.abs(candidate - x);
                if (distance < bestX) {
                    bestX = distance;
                    snappedX = candidate;
                }
            }

            for (const candidate of [other.y + otherHeight, other.y - height, other.y, other.y + otherHeight - height]) {
                const distance = Math.abs(candidate - y);
                if (distance < bestY) {
                    bestY = distance;
                    snappedY = candidate;
                }
            }
        }

        for (const other of others) {
            const otherWidth = other.width / other.scale;
            const otherHeight = other.height / other.scale;

            const overlapX = Math.min(snappedX + width, other.x + otherWidth) - Math.max(snappedX, other.x);
            const overlapY = Math.min(snappedY + height, other.y + otherHeight) - Math.max(snappedY, other.y);

            if (overlapX > 0 && overlapY > 0) {
                if (overlapX < overlapY)
                    snappedX += snappedX < other.x ? -overlapX : overlapX;
                else
                    snappedY += snappedY < other.y ? -overlapY : overlapY;
            }
        }

        return {
            x: Math.round(snappedX),
            y: Math.round(snappedY)
        };
    }

    // ---- relative placement ----------------------------------------------
    //
    // Moves `name` to sit on the given side of every OTHER enabled output,
    // which is the whole arrangement question when there are two screens and
    // a reasonable default when there are more. Coordinates are logical
    // (mode / scale) since that's the space Hyprland positions monitors in,
    // and negative ones are fine — the layout doesn't have to start at 0,0.
    function placeRelative(name, side) {
        const target = root.monitorByName(name);
        const others = root.enabledMonitors.filter(m => m.name !== name);
        if (!target || others.length === 0)
            return;

        let minX = Infinity;
        let minY = Infinity;
        let maxX = -Infinity;
        let maxY = -Infinity;

        for (const m of others) {
            minX = Math.min(minX, m.x);
            minY = Math.min(minY, m.y);
            maxX = Math.max(maxX, m.x + m.width / m.scale);
            maxY = Math.max(maxY, m.y + m.height / m.scale);
        }

        const width = target.width / target.scale;
        const height = target.height / target.scale;
        let x = minX;
        let y = minY;

        switch (side) {
        case "left":
            x = minX - width;
            break;
        case "right":
            x = maxX;
            break;
        case "up":
            y = minY - height;
            break;
        case "down":
            y = maxY;
            break;
        }

        root.applyAll([
            root.keepGeometry(target, {
                position: Math.round(x) + "x" + Math.round(y)
            })
        ]);
    }

    // ---- whole-layout presets (Win+P style) ------------------------------

    // Target first, THEN disable the rest — the other order briefly leaves
    // zero enabled outputs, which is a good way to lose the session.
    // Mode and scale are carried over from whatever the output is already
    // running rather than reset to "preferred"/"auto": letting Hyprland
    // re-pick them turns a layout change into a surprise rescale (auto picks
    // 1.5 for this laptop panel, which is not what was configured).
    function keepGeometry(monitor, overrides) {
        return Object.assign({
            output: monitor.name,
            disabled: false,
            mode: root.currentModeValue(monitor) ?? "preferred",
            scale: monitor.scale
        }, overrides);
    }

    function useOnly(name) {
        const target = root.monitorByName(name);
        const changes = [
            target ? root.keepGeometry(target, {
                position: "0x0"
            }) : {
                output: name,
                disabled: false,
                mode: "preferred",
                position: "0x0",
                scale: "auto"
            }
        ];

        for (const m of root.monitors) {
            if (m.name !== name)
                changes.push({
                    output: m.name,
                    disabled: true
                });
        }

        root.applyAll(changes);
    }

    function extend() {
        root.applyAll(root.monitors.map(m => root.keepGeometry(m, {
                    position: "auto"
                })));
    }

    // An explicit `position` is what CLEARS an existing mirror (in Hyprland
    // the mirror lives in the rule's position slot), so the source monitor
    // gets one and the followers get `mirror` instead.
    function mirrorTo(sourceName) {
        const source = root.monitorByName(sourceName);
        const changes = [
            source ? root.keepGeometry(source, {
                position: "0x0"
            }) : {
                output: sourceName,
                disabled: false,
                mode: "preferred",
                position: "0x0",
                scale: "auto"
            }
        ];

        for (const m of root.monitors) {
            if (m.name !== sourceName)
                changes.push({
                    output: m.name,
                    disabled: false,
                    mirror: sourceName,
                    scale: m.scale
                });
        }

        root.applyAll(changes);
    }

    // ---- persistence ------------------------------------------------------
    //
    // Applying a monitor change at runtime is NOT enough on its own: anything
    // that makes Hyprland reload its config re-runs config/monitors.lua and
    // overwrites whatever was set here. That happens constantly on this setup
    // — the wallpaper carousel runs matugen, matugen rewrites
    // ~/.config/hypr/colors.lua, and Hyprland reloads on its own config files
    // changing — which is why a layout chosen in the GUI used to revert after
    // a few seconds.
    //
    // So every change is also written out as Lua, which monitors.lua loads
    // last (see its tail) and which therefore wins over the defaults above it.
    readonly property string generatedPath: Quickshell.env("HOME") + "/.config/hypr/config/monitors-generated.lua"

    // Built as Lua and written by Hyprland's own Lua runtime (see
    // persistSnippet) rather than through a FileView: a FileView that had
    // read the file and then loses it on disk stays in a failed state and
    // silently stops writing, which is a nasty way for persistence to break.
    function buildLayoutLua(layout) {
        const enabled = layout.filter(m => !m.disabled);

        // Never write a layout with nothing enabled — on reload that would
        // leave the machine with no usable display at all.
        if (enabled.length === 0)
            return;

        const lines = ["-- Generated by the shell's display manager (services/Displays.qml).", "-- Rewritten on every change made there, so hand edits WILL be lost —", "-- edit config/monitors.lua instead, which loads this file last.", "", "local present = {}", "for _, monitor in ipairs(hl.get_monitors()) do", "    present[monitor.name] = true", "end", ""];

        for (const m of enabled)
            lines.push(root.luaCall(m));

        const disabled = layout.filter(m => m.disabled);
        if (disabled.length > 0) {
            // Guarded on one of the enabled screens actually being connected:
            // without that, unplugging the external monitor would leave the
            // laptop panel disabled by this very file, i.e. no display at all.
            const guard = enabled.map(m => 'present["' + m.output + '"]').join(" or ");

            lines.push("");
            lines.push("-- Off only while one of the screens above is actually connected, so");
            lines.push("-- undocking can't leave this machine without a usable display.");
            lines.push("if " + guard + " then");

            for (const m of disabled)
                lines.push("    " + root.luaCall({
                    output: m.output,
                    disabled: true
                }));

            lines.push("end");
        }

        lines.push("");
        return lines.join("\n");
    }

    // Lua that writes the layout file, appended to the very same eval that
    // applies the change — so applying and persisting can't get out of order,
    // and the file is written by the runtime that will later read it back.
    // [==[ ]==] long-bracket quoting keeps the generated Lua verbatim, no
    // escaping of the quotes and newlines it is full of.
    function persistSnippet(layout) {
        const content = root.buildLayoutLua(layout);
        if (!content)
            return null;

        return 'local file = io.open("' + root.generatedPath + '", "w")\n' + "file:write([==[\n" + content + "]==])\n" + "file:close()";
    }

    // ---- per-screen bar visibility ---------------------------------------
    // Persisted in config.json (bar.hiddenScreens) so a screen the bar was
    // turned off on stays that way across restarts.

    function barHiddenOn(name) {
        return (Settings.bar.hiddenScreens ?? []).indexOf(name) !== -1;
    }

    function setBarHidden(name, hidden) {
        const list = Settings.bar.hiddenScreens ?? [];
        if (hidden === (list.indexOf(name) !== -1))
            return;

        // Reassigned, not mutated — JsonAdapter only persists on a real
        // property write (same reason Reminders rebuilds its array).
        Settings.bar.hiddenScreens = hidden ? [...list, name] : list.filter(n => n !== name);
    }

    function toggleBar(name) {
        root.setBarHidden(name, !root.barHiddenOn(name));
    }

    function toggleBarOnFocused() {
        if (root.focusedName)
            root.toggleBar(root.focusedName);
    }
}
