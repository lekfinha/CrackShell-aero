pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Currency
// --------
// Exchange rates from open.er-api.com (no API key, no sign-up), all
// quoted against USD, cached to disk and refreshed a couple of times a
// day at most. Any pair is a cross-rate off that one table, so a
// conversion costs nothing and never touches the network — which is the
// point: the converter view re-converts on every keystroke, and only
// ensureFresh() (called when the view opens) can ever start a fetch.
//
// The request carries nothing but the URL. No identifiers, no headers.
//
// Rates live in ~/.local/state and not in config/: they are fetched
// runtime data, not something anyone hand-edits — the same distinction
// Reminders.qml draws.
Singleton {
    id: root

    readonly property string storagePath: Quickshell.env("HOME") + "/.local/state/quickshell/rates.json"

    // Six hours. The source itself updates roughly daily, so this is
    // already generous; it mostly exists so a shell left open for days
    // doesn't drift onto a stale table.
    readonly property int maxAgeMs: 6 * 60 * 60 * 1000

    property bool loading: false
    property string errorMessage: ""

    readonly property var rates: adapter.rates
    // When we last fetched, as epoch ms. The source's own publication
    // date would be nicer to show, but a JsonAdapter string property
    // round-tripped through this file came back empty every time while
    // the numbers persisted fine, and the fetch time answers the only
    // question the view actually asks: how old is this table?
    readonly property double fetchedAt: adapter.fetchedAt
    readonly property bool stale: Date.now() - adapter.fetchedAt > root.maxAgeMs

    // The short list the converter offers. The API returns 160-odd
    // currencies; a dropdown of 160 rows is worse than no dropdown, and
    // these are the ones that actually come up here.
    readonly property var currencies: ["CLP", "USD", "EUR", "GBP", "BRL", "ARS", "PEN", "MXN", "JPY", "CNY", "CAD", "AUD"]

    // Same best-effort mkdir as Reminders.qml: writeAdapter() fails
    // silently with no parent directory to write into.
    Process {
        running: true
        command: ["mkdir", "-p", Quickshell.env("HOME") + "/.local/state/quickshell"]
    }

    FileView {
        id: fileView
        path: root.storagePath
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            property var rates: ({})
            // Epoch ms of our own last successful fetch — what both the
            // staleness check and the "updated at" line read.
            property double fetchedAt: 0
        }
    }

    // The only entry point that may hit the network, and only if the cache
    // is actually old. Views call this when they open, never per keystroke.
    function ensureFresh() {
        if (root.loading)
            return;
        if (!root.stale && Object.keys(adapter.rates).length > 0)
            return;
        root.refresh();
    }

    function refresh() {
        root.loading = true;
        root.errorMessage = "";
        fetchProcess.running = false;
        fetchProcess.running = true;
    }

    // Cross-rate through USD, which is the base every rate is quoted in.
    // Returns NaN when either leg is missing so callers can tell "no data
    // yet" from a real zero.
    function convert(amount, from, to) {
        const rates = adapter.rates;
        if (!rates || !rates[from] || !rates[to])
            return NaN;
        return amount * (rates[to] / rates[from]);
    }

    Process {
        id: fetchProcess
        command: ["curl", "-sfL", "--max-time", "15", "https://open.er-api.com/v6/latest/USD"]

        // Drained for the same pipe-deadlock reason as everywhere else a
        // Process is used in this shell.
        stderr: StdioCollector {}

        stdout: StdioCollector {
            id: collector
            onStreamFinished: {
                root.loading = false;
                try {
                    const payload = JSON.parse(collector.text);
                    if (payload.result !== "success" || !payload.rates)
                        throw new Error("unexpected payload");
                    adapter.rates = payload.rates;
                    adapter.fetchedAt = Date.now();
                } catch (e) {
                    // The cached table stays in place — a failed refresh
                    // should degrade to yesterday's rates, not to nothing.
                    root.errorMessage = String(e);
                }
            }
        }
    }
}
