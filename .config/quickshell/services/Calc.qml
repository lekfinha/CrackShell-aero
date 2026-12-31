pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Calc
// -----
// Wraps `qalc` (libqalculate's CLI — handles unit conversions, not just
// arithmetic, for free). This is THE calculation engine for the whole
// shell: the launcher's "=" mode, the tools calculator and the unit
// converter all go through it, so a gadget skin only has to draw keys and
// hand the expression over. One-shot process per evaluation, debounced so
// a full qalc invocation doesn't fire on every single keystroke while
// typing an expression.
//
// Two access patterns, deliberately separate:
//
// - evaluate()/result/computing/errored: the single debounced slot the
//   launcher drives. There is only one of these, so only one consumer at
//   a time can use it.
// - request(expr, callback): fire-and-forget, one private process per
//   call. Any number of views can have evaluations in flight at once
//   without clobbering each other's results — which is what the tools
//   calculator (display) and the converter (two unit fields) need.
//
// Deliberately side-effect-free to read: `computing`/`result`/`errored`
// are just state, and `resultReady` fires once qalc's output is parsed.
// The launcher calls evaluate() itself to trigger a computation — reading
// these properties elsewhere never re-triggers one. That separation
// matters: Launcher.qml rebuilds its calc entry both when the query
// changes AND when resultReady fires, and the second case must not call
// evaluate() again or it'd restart the debounce forever.

Singleton {
    id: root

    property string expression: ""
    property string result: ""
    property bool computing: false
    property bool errored: false

    signal resultReady

    // Trig angle mode, shared by every consumer so the launcher and the
    // tools calculator can't disagree about what sin(30) means. qalc's own
    // default is radians.
    property bool degrees: false

    // Memory register, as a qalc-readable string. Lives on the engine and
    // not in a view so that two different calculator skins show the same
    // memory, and so M+ can be computed by the engine itself instead of
    // reimplementing arithmetic in QML.
    property string memory: "0"

    // `decimal comma off` is not cosmetic: under a Spanish locale qalc
    // reads "." as a thousands separator, so "1.5+1" silently evaluated to
    // 16. Every key pad and every converter field in this shell types a
    // dot for the decimal point, so the engine has to agree.
    function _argv(expr) {
        const args = ["qalc", "-t", "-set", "decimal comma off"];
        if (root.degrees)
            args.push("-set", "angle unit degrees");
        args.push(expr);
        return args;
    }

    // One-shot evaluation with its own process, for consumers that can't
    // share the single evaluate() slot. `callback` receives the trimmed
    // qalc output, or "" if it produced nothing / had to be killed.
    function request(expr, callback) {
        if (!expr || expr.trim().length === 0) {
            callback("");
            return;
        }
        oneShot.createObject(root, {
            expression: expr,
            callback: callback
        });
    }

    Component {
        id: oneShot

        Process {
            id: proc

            required property string expression
            required property var callback
            // Guards against reporting twice when the watchdog fires at
            // almost the same moment the output arrives.
            property bool reported: false

            function report(text) {
                if (proc.reported)
                    return;
                proc.reported = true;
                proc.callback(text);
                proc.destroy();
            }

            command: root._argv(proc.expression)
            running: true

            stdout: StdioCollector {
                id: oneShotOut
                onStreamFinished: proc.report(oneShotOut.text.trim())
            }

            // Drained for the same pipe-deadlock reason as the long-lived
            // process below.
            stderr: StdioCollector {}

            // Same ceiling as the shared slot's watchdog: a hung qalc must
            // not leave a view waiting on a callback forever (and must not
            // leak this object either).
            //
            // Declared as a property, not as a child: Process has no
            // default property, so a bare Timer here is "Cannot assign to
            // non-existent default property" and takes the whole config
            // down with it.
            property Timer watchdog: Timer {
                interval: 3000
                running: true
                onTriggered: {
                    proc.running = false;
                    proc.report("");
                }
            }
        }
    }

    function evaluate(expr) {
        root.expression = expr;

        if (!expr || expr.trim().length === 0) {
            root.computing = false;
            root.errored = false;
            root.result = "";
            watchdog.stop();
            if (qalcProcess.running)
                qalcProcess.running = false;
            return;
        }

        root.computing = true;
        root.errored = false;
        debounce.restart();
    }

    Timer {
        id: debounce
        interval: 200
        onTriggered: root._run()
    }

    // Hard ceiling on how long a single evaluation can leave the UI
    // stuck on "Calculating…" — if qalc hangs (e.g. blocked writing to
    // an unread stderr pipe, or some pathological input that makes it
    // wait on stdin) this is what actually unsticks things, rather than
    // relying on the process to ever exit on its own.
    Timer {
        id: watchdog
        interval: 3000
        onTriggered: {
            if (qalcProcess.running)
                qalcProcess.running = false;
            root.computing = false;
            root.errored = true;
            root.result = "";
            root.resultReady();
        }
    }

    function _run() {
        if (qalcProcess.running) {
            // Actively kill the stale run rather than waiting on it — if
            // it was ever going to hang, waiting would just get stuck
            // forever instead of recovering. Qt.callLater defers the
            // restart to the next event-loop tick so the SIGTERM has a
            // moment to actually take effect before we reuse the same
            // Process instance.
            qalcProcess.running = false;
            Qt.callLater(() => root._startProcess());
            return;
        }
        root._startProcess();
    }

    function _startProcess() {
        qalcProcess.command = root._argv(root.expression);
        qalcProcess.running = true;
        watchdog.restart();
    }

    Process {
        id: qalcProcess
        running: false

        stdout: StdioCollector {
            id: collector
            onStreamFinished: {
                watchdog.stop();
                root.computing = false;
                const text = collector.text.trim();
                if (text.length === 0) {
                    root.errored = true;
                    root.result = "";
                } else {
                    root.errored = false;
                    root.result = text;
                }
                root.resultReady();
            }
        }

        // Collecting this too, even unused, matters: with only stdout
        // captured, any meaningful output qalc sends to stderr (parse
        // warnings, etc.) can fill the OS pipe buffer with nothing
        // draining it, which blocks the child process indefinitely —
        // a classic subprocess deadlock, and a very plausible cause of
        // "stuck on Calculating… forever."
        stderr: StdioCollector {}
    }
}
