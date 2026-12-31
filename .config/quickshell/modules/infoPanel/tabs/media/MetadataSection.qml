import QtQuick
import qs.services
import qs.modules.infoPanel
import qs.widgets
import qs.config

// Deliberately plain right now: no styling beyond basic text, no truncation
// handling for very long titles/albums yet, no fade-in on track change.
// Purpose of this version is purely to confirm Media's properties update
// live off the real mpd-mpris bridge before any of that polish gets added.
Item {
    id: root

    implicitHeight: column.implicitHeight

    // Click the track to bring the player's own window up — the metadata
    // is the one part of the card that already names an application.
    //
    // Always live, even when nothing can be raised: disabling it would let
    // the click through to the card behind, which opens the full-screen
    // visualisation — clicking a song title is not a request for that.
    MouseArea {
        anchors.fill: column
        cursorShape: Media.canRaise ? Qt.PointingHandCursor : Qt.ArrowCursor

        // The panel goes first: Hyprland won't move window focus while a
        // layer surface holds exclusive keyboard focus, so raising with
        // the panel still up is a silent no-op. The delay just outlasts
        // the close animation.
        // ponytail: fixed 200ms, tie it to the panel's own close signal if
        // that animation ever changes.
        onClicked: {
            InfoPanel.close();
            raiseTimer.restart();
        }
    }

    Timer {
        id: raiseTimer
        interval: 200
        onTriggered: Media.raise()
    }

    Column {
        id: column
        width: parent.width
        spacing: 2

        MarqueeText {
            width: parent.width
            text: Media.available ? (Media.title || Strings.tr("media.unknownTitle")) : Strings.tr("media.nothing")
            color: MediaColors.md3.on_surface
            font.pixelSize: 18
            font.bold: true
        }

        MarqueeText {
            width: parent.width
            visible: Media.available
            text: Media.artist || Strings.tr("media.unknownArtist")
            color: MediaColors.md3.on_surface_variant
            font.pixelSize: 16
        }

        MarqueeText {
            width: parent.width
            visible: Media.available
            text: Media.album || ""
            color: MediaColors.md3.on_surface_variant
            font.pixelSize: 14
        }
    }
}
