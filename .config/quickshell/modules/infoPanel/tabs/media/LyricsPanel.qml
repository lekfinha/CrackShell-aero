import QtQuick

import qs.config
import qs.services

// LyricsPanel
// -----------
// The words, following the song. Used twice — in the side panel next to
// the media card, and down the left quarter of the full-screen view — so
// it owns the scrolling and the states and nothing else.
//
// When the source has timings the list drives itself and the current line
// sits a third of the way down, which is where your eye expects the next
// line to come from. When it doesn't, the list is yours: plain text you
// scroll with the wheel.
Item {
    id: root

    property color textColor: MediaColors.md3.on_surface
    property color dimColor: MediaColors.md3.on_surface_variant
    property color accentColor: MediaColors.md3.primary
    property int fontSize: 13

    readonly property bool following: Lyrics.synced

    Text {
        anchors.centerIn: parent
        width: parent.width - 24
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        visible: !Lyrics.available
        color: root.dimColor
        font.pixelSize: root.fontSize
        text: {
            if (!Media.available)
                return Strings.tr("media.nothing");
            if (Lyrics.state === "loading")
                return Strings.tr("lyrics.loading");
            if (Lyrics.state === "none")
                return Strings.tr("lyrics.none");
            return "";
        }
    }

    ListView {
        id: list

        anchors.fill: parent
        visible: Lyrics.available
        clip: true
        spacing: 6
        model: Lyrics.lines

        // Room to park the first and last lines where the reading
        // position is, instead of pinned to the edges.
        topMargin: height / 3
        bottomMargin: height / 2

        // A synced list follows the song; an unsynced one is a document
        // and the wheel belongs to the reader.
        interactive: true
        currentIndex: Lyrics.currentLine
        highlightMoveDuration: 420
        preferredHighlightBegin: height / 3
        preferredHighlightEnd: height / 3
        highlightRangeMode: root.following ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange

        delegate: Text {
            required property var modelData
            required property int index

            width: list.width - 20
            x: 10
            text: modelData.text.length > 0 ? modelData.text : "·"
            wrapMode: Text.WordWrap
            font.pixelSize: root.fontSize
            font.bold: root.following && index === Lyrics.currentLine
            color: {
                if (!root.following)
                    return root.textColor;
                if (index === Lyrics.currentLine)
                    return root.accentColor;
                return index < Lyrics.currentLine ? root.dimColor : root.textColor;
            }
            opacity: !root.following || index === Lyrics.currentLine ? 1 : 0.65

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }
    }
}
