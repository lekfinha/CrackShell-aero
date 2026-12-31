pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Place search for the weather tab's location field.
//
// Open-Meteo's geocoding API: no key, and it answers in the shell's own
// language, so "Santiago" comes back as "Santiago de Chile / Región
// Metropolitana / Chile" rather than a bare name you still have to guess
// at. That disambiguation is the whole point — typing a city name into
// wttr.in and getting a different city with a similar name is what this
// replaces.
//
// Same multi-singleton-per-folder convention as the rest of services/:
//   import qs.services
// then Geocode.*.
Singleton {
    id: root

    // What the user has typed. Writing it starts a (debounced) search.
    property string query: ""

    // [{ name, admin1, country, latitude, longitude, label }], nearest
    // match first. Open-Meteo orders by relevance and population, which is
    // why the capital wins over the village of the same name.
    property var results: []

    property bool loading: false

    // Below this there's nothing useful to match on and the API starts
    // returning noise.
    readonly property int minLength: 2
    readonly property int maxResults: 6

    function clear() {
        debounce.stop();
        fetch.running = false;
        results = [];
        loading = false;
    }

    onQueryChanged: {
        if (query.trim().length < minLength) {
            clear();
            return;
        }
        debounce.restart();
    }

    Timer {
        id: debounce
        interval: 250
        onTriggered: {
            root.loading = true;
            // Cancel whatever was in flight: its answer is for a prefix the
            // user has already typed past.
            fetch.running = false;
            fetch.running = true;
        }
    }

    Process {
        id: fetch

        command: ["curl", "-s", "https://geocoding-api.open-meteo.com/v1/search?count=" + root.maxResults + "&language=" + Strings.current + "&name=" + encodeURIComponent(root.query.trim())]

        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                try {
                    root.apply(JSON.parse(text));
                } catch (e) {
                    root.results = [];
                }
            }
        }
    }

    function apply(data) {
        const rows = (data && data.results) || [];
        results = rows.map(r => {
            // "Santiago de Chile · Región Metropolitana, Chile" — the region
            // is what separates two places that share a name inside one
            // country, so it stays even though it makes the line long.
            const parts = [r.admin1, r.country].filter(p => p && p !== r.name);
            return {
                name: r.name,
                admin1: r.admin1 ?? "",
                country: r.country ?? "",
                latitude: r.latitude,
                longitude: r.longitude,
                label: r.name,
                detail: parts.join(", ")
            };
        });
    }
}
