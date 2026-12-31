pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// IpLocation
// ----------
// A public IP and a rough location for it, from ipwho.is (no API key) —
// this machine's by default, or any address passed to lookup(). Nothing
// is cached and nothing is scheduled: lookup() runs only when the user
// presses the button or hits Enter, because this is a question about the
// network you are on right now, and because a shell that phones out on
// every start is a shell that leaks your whereabouts to a third party you
// never asked about.
//
// The request carries nothing but the URL — with no address in the path
// the endpoint reports on whatever it sees the request coming from. No
// identifiers, no headers, no payload.
Singleton {
    id: root

    property bool loading: false
    property string errorMessage: ""

    // The address the current result is about, empty for this machine. It
    // is what gets appended to the URL, so it is set before the request
    // starts and nothing else ever reaches the path.
    property string queriedAddress: ""

    property string ip: ""
    property string city: ""
    property string region: ""
    property string country: ""
    property string org: ""
    property string timezone: ""
    property real latitude: 0
    property real longitude: 0

    readonly property bool hasResult: root.ip.length > 0

    readonly property string place: [root.city, root.region, root.country].filter(part => part.length > 0).join(", ")

    // Loose on purpose: we only need to keep an empty or obviously-wrong
    // string from becoming a request. ipwho.is is the authority on whether
    // an address is real, and it answers success:false when it isn't.
    function looksLikeAddress(text) {
        const candidate = text.trim();
        if (/^[0-9]{1,3}(\.[0-9]{1,3}){3}$/.test(candidate))
            return true;
        // IPv6 in any of its shortened spellings: hex groups and colons,
        // with at least one colon to tell it from a bare number.
        return candidate.indexOf(":") >= 0 && /^[0-9A-Fa-f:]+$/.test(candidate);
    }

    // An empty address is the "my IP" case: ipwho.is with nothing in the
    // path reports on the requester.
    function lookup(address) {
        const target = (address || "").trim();
        if (target.length > 0 && !root.looksLikeAddress(target)) {
            root.errorMessage = Strings.tr("ip.invalid");
            return;
        }
        root.loading = true;
        root.errorMessage = "";
        root.queriedAddress = target;
        fetchProcess.running = false;
        fetchProcess.running = true;
    }

    Process {
        id: fetchProcess
        // -f would turn the API's own 4xx explanations into an empty body,
        // so the readable "Invalid IP address" is kept by not using it.
        command: ["curl", "-sL", "--max-time", "15", "https://ipwho.is/" + root.queriedAddress]

        stderr: StdioCollector {}

        stdout: StdioCollector {
            id: collector
            onStreamFinished: {
                root.loading = false;
                try {
                    const payload = JSON.parse(collector.text);
                    if (!payload.success)
                        throw new Error(payload.message || Strings.tr("ip.failed"));
                    root.ip = payload.ip || "";
                    root.city = payload.city || "";
                    root.region = payload.region || "";
                    root.country = payload.country || "";
                    root.timezone = payload.timezone ? payload.timezone.id || "" : "";
                    root.org = payload.connection ? payload.connection.isp || "" : "";
                    root.latitude = payload.latitude || 0;
                    root.longitude = payload.longitude || 0;
                } catch (e) {
                    // String(Error) prefixes "Error: "; the view shows this
                    // to a human, so hand over just the message.
                    root.errorMessage = e.message || String(e);
                    // Drop the old readout: leaving it up next to an error
                    // about a different address reads as if that address
                    // resolved to the previous one's city.
                    root.ip = "";
                }
            }
        }
    }
}
