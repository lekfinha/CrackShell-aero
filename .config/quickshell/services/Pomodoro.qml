pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Pomodoro
// --------
// The timer's whole state machine and its clock, so the tools popup can
// be closed (or never opened) without the countdown stopping — the view
// in modules/miscApps/actions/PomodoroOptions.qml only renders this and
// calls start/pause/skip/reset.
//
// The cycle is derived rather than stored. With N work blocks before the
// long break the phases run work, short, work, short, ..., work, long,
// which is exactly 2N slots where the even ones are work, the final odd
// one is the long break and every other odd one is a short break. So a
// single integer encodes both "which phase" and "which block are we on",
// advancing is one modulo, and changing the block count mid-cycle can't
// leave a stale array of phases behind.
//
// Everything is backed by Settings.pomodoro (config.json): the
// durations are the user's settings and have to persist anyway, and
// putting the deadline next to them is what lets a running timer
// survive a shell reload — see `deadline` below.
Singleton {
    id: root

    readonly property int blocks: Math.max(1, Settings.pomodoro.blocks)
    readonly property int cycleLength: 2 * root.blocks

    // Index into that derived cycle. Also the only thing reset() touches
    // besides the clock.
    //
    // This and the two clock properties below are seeded from config and
    // then owned locally, which matters more than it looks: assigning a
    // JsonObject property does NOT notify its readers in the same tick,
    // so a state machine that read its own writes back through
    // Settings.pomodoro saw the OLD deadline immediately after setting a
    // new one — the end-of-phase check then fired again, and again, until
    // the stack blew ("Maximum call stack size exceeded"). Assigning any
    // of these breaks the seed binding, which is exactly what we want:
    // disk decides the initial value, this singleton decides afterwards,
    // and the handlers below write each change back out for persistence.
    property int phaseIndex: Settings.pomodoro.phaseIndex

    // "work" | "short" | "long" — the view turns these into Spanish via
    // Strings.tr("pomodoro.phase." + phase).
    readonly property string phase: root._phaseAt(root.phaseIndex)

    // 1-based, for "block 2 of 4".
    readonly property int block: Math.floor(root.phaseIndex / 2) + 1

    // Epoch ms at which the current phase ends, 0 when nothing is
    // counting. An absolute deadline rather than a remaining-seconds
    // counter is what makes this survive a hot reload: the singleton is
    // recreated, re-reads this number out of config.json and the
    // countdown simply resumes where wall-clock time left it, instead of
    // restarting from the top of the phase.
    property double deadline: Settings.pomodoro.deadline

    // Milliseconds left when the user paused, 0 otherwise. Pausing can't
    // keep using the deadline (wall clock would run through it), so the
    // leftover is stored and turned back into a deadline on resume.
    property double pausedRemaining: Settings.pomodoro.pausedRemaining

    // Write-through persistence. Cheap: these only change on a phase
    // transition or a button press, never on a tick.
    onPhaseIndexChanged: Settings.pomodoro.phaseIndex = root.phaseIndex
    onDeadlineChanged: Settings.pomodoro.deadline = root.deadline
    onPausedRemainingChanged: Settings.pomodoro.pausedRemaining = root.pausedRemaining

    readonly property bool running: root.deadline > 0
    readonly property bool paused: !root.running && root.pausedRemaining > 0

    // Ticks only while something is actually counting down, so an idle or
    // paused timer costs nothing.
    property double now: Date.now()

    // The tick is also the only thing that can end a phase on its own.
    // The check lives here rather than in an onNowChanged handler so it
    // can't re-enter: advance() moves the clock itself, and a property
    // handler reacting to that would call advance() from inside
    // advance().
    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: {
            root.now = Date.now();
            if (root.running && root.now >= root.deadline)
                root.advance(true);
        }
    }

    function _phaseAt(index) {
        if (index % 2 === 0)
            return "work";
        return index === root.cycleLength - 1 ? "long" : "short";
    }

    function _durationMs(index) {
        switch (root._phaseAt(index)) {
        case "work":
            return Settings.pomodoro.workMinutes * 60000;
        case "short":
            return Settings.pomodoro.shortBreakMinutes * 60000;
        default:
            return Settings.pomodoro.longBreakMinutes * 60000;
        }
    }

    readonly property double phaseMs: root._durationMs(root.phaseIndex)

    // What the view shows. Idle falls back to the full phase length so the
    // display reads "25:00" before the first start rather than "00:00".
    readonly property double remainingMs: root.running ? Math.max(0, root.deadline - root.now) : root.paused ? root.pausedRemaining : root.phaseMs

    readonly property real progress: root.phaseMs > 0 ? 1 - root.remainingMs / root.phaseMs : 0

    // mm:ss. Hours would need a third field and the longest phase anyone
    // sets here is still minutes, so two fields is the whole format.
    readonly property string remainingText: {
        const total = Math.ceil(root.remainingMs / 1000);
        const mm = Math.floor(total / 60);
        const ss = total % 60;
        return (mm < 10 ? "0" : "") + mm + ":" + (ss < 10 ? "0" : "") + ss;
    }

    function start() {
        root.now = Date.now();
        // Resuming uses the stored leftover; a cold start uses the full
        // phase. Either way the result is an absolute deadline.
        root.deadline = root.now + (root.paused ? root.pausedRemaining : root.phaseMs);
        root.pausedRemaining = 0;
    }

    function pause() {
        if (!root.running)
            return;
        root.pausedRemaining = Math.max(1000, root.deadline - Date.now());
        root.deadline = 0;
    }

    function toggle() {
        if (root.running)
            root.pause();
        else
            root.start();
    }

    // Jump to the next phase. `announce` is false for the skip button: a
    // phase the user cut short themselves doesn't need telling them about,
    // and this keeps it to exactly one notification per natural
    // transition.
    function advance(announce) {
        const next = (root.phaseIndex + 1) % root.cycleLength;
        if (announce)
            root._announce(next);
        root.phaseIndex = next;
        root.pausedRemaining = 0;
        // A natural end rolls straight into the next phase — that
        // continuity is the point of a cycle — while a manual skip lands
        // the next phase paused at its full length, waiting on start.
        root.deadline = announce ? Date.now() + root._durationMs(next) : 0;
        root.now = Date.now();
    }

    function skip() {
        root.advance(false);
    }

    function reset() {
        root.deadline = 0;
        root.pausedRemaining = 0;
        root.phaseIndex = 0;
    }

    // Also what the tool calls when another sound is picked, to hear it.
    function ring() {
        if (Settings.pomodoro.sound)
            Quickshell.execDetached(["pw-play", "/usr/share/sounds/" + Settings.pomodoro.sound]);
    }

    // Through the shell's own notification service rather than
    // notify-send: these appear in the toast stack and the notification
    // history like everything else the shell says, and cost no process.
    function _announce(next) {
        root.ring();
        Notifications.notify({
            appName: "Pomodoro",
            // It has just rung.
            quiet: true,
            summary: Strings.tr("pomodoro.ended." + root._phaseAt(root.phaseIndex)),
            body: Strings.tr("pomodoro.starting." + root._phaseAt(next)) + " (" + Math.round(root._durationMs(next) / 60000) + " min)"
        });
    }

}
