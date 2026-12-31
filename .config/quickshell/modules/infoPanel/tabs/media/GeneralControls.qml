import QtQuick
import qs.services
import qs.widgets
import qs.config

// One row: shuffle | previous | play/pause | next | loop. Shuffle and loop
// live here rather than in ExtraActionsColumn — they're playback behavior,
// not miscellaneous actions like player-switching, per the tab spec.
Item {
    id: root

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    // Icon names are placeholders matching common naming conventions —
    // swap for whatever actually exists in assets/icons/. The loop button
    // swaps icon per state instead of needing 3 separate assets with a
    // dot/badge treatment — simplest starting point, revisit if "off" vs
    // "track" vs "playlist" need a more distinct visual than icon swap.
    readonly property var loopIconNames: ({
            0: "media/repeat-off" // MprisLoopState.None
            ,
            1: "media/repeat-one"     // MprisLoopState.Playlist
            ,
            2: "media/repeat"  // MprisLoopState.Track
        })

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 12

        PanelIconButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: Media.shuffle ? "media/shuffle" : "media/shuffle-off"
            iconSize: 22
            enabled: Media.available
            onClicked: Media.toggleShuffle()
        }

        PanelIconButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "media/previous"
            iconSize: 26
            enabled: Media.canGoPrevious
            onClicked: Media.previous()
        }

        // Primary action — bigger than its neighbors, no checked state
        // (play/pause is reflected via icon swap, not a toggle highlight).
        PanelIconButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: Media.isPlaying ? "media/pause" : "media/play"
            iconSize: 36
            padding: 8
            color: MediaColors.md3.on_surface
            backgroundColor: MediaColors.md3.surface_container_high
            hoveredColor: MediaColors.md3.on_primary
            hoveredBackgroundColor: MediaColors.md3.primary
            enabled: Media.available
            onClicked: Media.playPause()
        }

        PanelIconButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "media/next"
            iconSize: 26
            enabled: Media.canGoNext
            onClicked: Media.next()
        }

        PanelIconButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: root.loopIconNames[Media.loopState] ?? "media/repeat-off"
            iconSize: 22
            enabled: Media.available
            onClicked: Media.cycleLoop()
        }
    }
}
