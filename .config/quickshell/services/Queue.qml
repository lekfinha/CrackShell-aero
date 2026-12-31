pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What's queued up in the active player.
//
// MPRIS has an interface for that, TrackList, and hardly anyone implements
// it: VLC does, browsers and the streaming apps don't. For those there is no
// way to know what comes next, so this offers the other thing a playlist is
// for — what has been playing since the shell started, newest first.
Singleton {
    id: root

    // Set by whoever is showing the list; nobody asks the player otherwise.
    property bool watched: false

    // [{ title, artist, length (s), id, url, player }]
    property var history: []
    property var tracks: []

    readonly property bool live: root.tracks.length > 0
    readonly property var items: root.live ? root.tracks : root.history
    readonly property int currentIndex: root.live ? root.tracks.findIndex(t => t.id === root._currentId) : (Media.available && root.history.length > 0 ? 0 : -1)

    readonly property string _bus: Media.activePlayer?.dbusName ?? ""
    // Asked for along with the list: it's an object path, which QML can't
    // read out of the player's metadata.
    property string _currentId: ""
    readonly property var _track: Media.activePlayer?.uniqueId ?? 0

    function canPlay(track) {
        if (root.live)
            return true;
        // Only a player that says it opens this kind of address, and only
        // the one the song came from.
        const scheme = (track.url || "").split(":")[0];
        return scheme.length > 0 && track.player === root._bus && (Media.activePlayer?.supportedUriSchemes ?? []).indexOf(scheme) >= 0;
    }

    function play(track) {
        const call = ["busctl", "--user", "call", root._bus, "/org/mpris/MediaPlayer2"];
        if (root.live)
            Quickshell.execDetached(call.concat(["org.mpris.MediaPlayer2.TrackList", "GoTo", "o", track.id]));
        else if (root.canPlay(track))
            Quickshell.execDetached(call.concat(["org.mpris.MediaPlayer2.Player", "OpenUri", "s", track.url]));
    }

    // --- the player's own list ------------------------------------------------

    function _refresh() {
        if (!root.watched || root._bus.length === 0) {
            root.tracks = [];
            return;
        }
        reader.running = false;
        reader.command = ["sh", "-c", `
            call="busctl --user --json=short"
            ids=$($call get-property "$1" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.TrackList Tracks 2>/dev/null | jq -r '.data[:200][]') || exit 0
            [ -n "$ids" ] || exit 0
            $call get-property "$1" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player Metadata | jq -c .
            $call call "$1" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.TrackList GetTracksMetadata ao $(echo "$ids" | wc -l) $ids 2>/dev/null`, "sh", root._bus];
        reader.running = true;
    }

    onWatchedChanged: root._refresh()
    on_BusChanged: root._refresh()
    on_TrackChanged: root._refresh()

    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const [current, list] = text.trim().split("\n").map(line => JSON.parse(line).data);
                    root._currentId = current["mpris:trackid"]?.data ?? "";
                    root.tracks = list[0].map(t => ({
                                title: t["xesam:title"]?.data || decodeURIComponent((t["xesam:url"]?.data ?? "").split("/").pop()),
                                artist: (t["xesam:artist"]?.data ?? []).join(", "),
                                length: (t["mpris:length"]?.data ?? 0) / 1e6,
                                id: t["mpris:trackid"]?.data ?? ""
                            }));
                } catch (e) {
                    root.tracks = [];
                }
            }
        }
    }

    // --- what has been playing --------------------------------------------------

    // Players change the title first and the rest a moment later.
    Timer {
        id: settle
        interval: 1500
        onTriggered: {
            const player = Media.activePlayer;
            if (!player || !Media.title)
                return;
            const last = root.history[0];
            if (last && last.title === Media.title && last.artist === Media.artist)
                return;
            root.history = [
                {
                    title: Media.title,
                    artist: Media.artist,
                    length: player.length || 0,
                    url: String(player.metadata?.["xesam:url"] ?? ""),
                    player: root._bus
                }
            ].concat(root.history).slice(0, 100);
        }
    }

    Connections {
        target: Media
        function onTitleChanged() {
            settle.restart();
        }
        function onArtistChanged() {
            settle.restart();
        }
    }

    Component.onCompleted: settle.start()
}
