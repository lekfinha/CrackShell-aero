import QtQuick
import qs.config
import qs.services
import qs.widgets
import "extra"

// Seven buttons, tooltip on hover, popup on click — only one popup open at
// a time (activePopup tracks which). All of them open to the right
// except the lyrics, which need a column and get the other side of the
// card.
Item {
    id: root

    property string activePopup: "" // "", "volume", "player", "output", "lyrics", "visualizer", "equalizer", "settings"

    // What the lyrics panel hangs off: the whole tab, passed in, since it
    // opens on the far side of it.
    property Item cardItem: null

    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight

    Column {
        id: column
        spacing: 12

        PanelIconButton {
            palette: MediaColors.md3
            iconSize: 24
            padding: 6
            id: volumeButton
            iconName: Audio.currentVolumeIcon
            checked: root.activePopup === "volume"
            onClicked: root.activePopup = (root.activePopup === "volume" ? "" : "volume")
        }

        // Shows the active player's real system icon (e.g. Spotify's own
        // icon, Zen's own icon) via Media.resolveIconName —
        // falls back to the bundled media/music icon whenever that
        // resolves to nothing (no active player, or the lookup failed).
        PanelIconButton {
            palette: MediaColors.md3
            iconSize: 24
            padding: 6
            id: playerButton
            iconName: "media/music"
            appId: Media.available ? Media.activePlayer.desktopEntry : ""
            checked: root.activePopup === "player"
            onClicked: root.activePopup = (root.activePopup === "player" ? "" : "player")
        }

        PanelIconButton {
            palette: MediaColors.md3
            iconSize: 24
            padding: 6
            id: outputButton
            iconName: Audio.iconNameForSink(Audio.sink)
            checked: root.activePopup === "output"
            onClicked: root.activePopup = (root.activePopup === "output" ? "" : "output")
        }

        // Always here, even with the engine down. Changing the interval
        // restarts it, and a button that vanishes for the second that
        // takes would close its own menu out from under the click that
        // opened it. The menu says so instead.
        PanelIconButton {
            palette: MediaColors.md3
            iconSize: 24
            padding: 6
            id: lyricsButton
            iconName: "media/lyrics"
            checked: root.activePopup === "lyrics"
            onClicked: root.activePopup = (root.activePopup === "lyrics" ? "" : "lyrics")
        }

        PanelIconButton {
            palette: MediaColors.md3
            iconSize: 24
            padding: 6
            id: visualizerButton
            iconName: "media/visualizer"
            checked: root.activePopup === "visualizer"
            onClicked: root.activePopup = (root.activePopup === "visualizer" ? "" : "visualizer")
        }

        PanelIconButton {
            palette: MediaColors.md3
            iconSize: 24
            padding: 6
            id: equalizerButton
            iconName: "media/sliders-horizontal"
            checked: root.activePopup === "equalizer"
            onClicked: root.activePopup = (root.activePopup === "equalizer" ? "" : "equalizer")
        }

        PanelIconButton {
            palette: MediaColors.md3
            iconSize: 24
            padding: 6
            id: settingsButton
            iconName: "common/settings"
            checked: root.activePopup === "settings"
            onClicked: root.activePopup = (root.activePopup === "settings" ? "" : "settings")
        }
    }

    // Tooltips are siblings, not children — PanelIconButton has no
    // default content slot (unlike BarButtonBase), and Tooltip is a
    // PopupWindow anchored via `target` rather than parent/child anyway.
    Tooltip {
        target: volumeButton
        text: Strings.tr("media.volume")
    }
    Tooltip {
        target: playerButton
        text: Strings.tr("media.players")
    }
    Tooltip {
        target: outputButton
        text: Strings.tr("media.output")
    }
    Tooltip {
        target: lyricsButton
        text: Strings.tr("lyrics.title")
    }
    Tooltip {
        target: visualizerButton
        text: Strings.tr("viz.title")
    }
    Tooltip {
        target: equalizerButton
        text: Strings.tr("eq.title")
    }
    Tooltip {
        target: settingsButton
        text: Strings.tr("prefs.title")
    }

    VolumePopup {
        anchorItem: volumeButton
        open: root.activePopup === "volume"
        onDismissRequested: root.activePopup = ""
        volume: Audio.volume
        muted: Audio.muted
        onVolumeChangeRequested: newVolume => Audio.setVolume(newVolume)
    }

    PlayerSelectorPopup {
        anchorItem: playerButton
        open: root.activePopup === "player"
        onDismissRequested: root.activePopup = ""
    }

    OutputSelectorPopup {
        anchorItem: outputButton
        open: root.activePopup === "output"
        onDismissRequested: root.activePopup = ""
    }

    LyricsPopup {
        anchorItem: root.cardItem
        open: root.activePopup === "lyrics"
        onDismissRequested: root.activePopup = ""
    }

    VisualizerPopup {
        anchorItem: visualizerButton
        open: root.activePopup === "visualizer"
        onDismissRequested: root.activePopup = ""
    }

    EqualizerPopup {
        anchorItem: equalizerButton
        open: root.activePopup === "equalizer"
        onDismissRequested: root.activePopup = ""
    }

    MediaSettingsPopup {
        anchorItem: settingsButton
        open: root.activePopup === "settings"
        onDismissRequested: root.activePopup = ""
    }
}
