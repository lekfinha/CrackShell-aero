import QtQuick
import qs.config
import qs.services
import "seekbar"

// Layout:
//   [-------------------- track --------------------]
//   [elapsed]                              [duration]
//
// Timestamps sit directly below the track's start/end points (not
// flanking it at the sides) — trackArea spans the component's full width,
// and the two labels anchor underneath its left/right edges.
//
// What the track *looks* like lives in seekbar/: NyanTrack is the cat,
// RetroTrack the players and systems of the 2000s. This file keeps
// everything about what the bar means — where the head is, what a click
// maps to, when a drag commits — so a new look is one file and one line in
// `trackLook` below, and can't get the seeking wrong.
//
// Dragging doesn't touch Media at all until release — see dragging/
// dragPosition below.
Item {
    id: root

    property real labelVerticalSpacing: 4

    implicitHeight: trackArea.height + labelVerticalSpacing + startLabel.implicitHeight

    // --- drag state, local to this component ------------------------------
    property bool dragging: false
    property real dragPosition: 0

    readonly property real displayPosition: dragging ? dragPosition : Media.position

    function formatTime(totalSeconds) {
        if (!totalSeconds || totalSeconds < 0 || isNaN(totalSeconds))
            return "0:00";
        const total = Math.floor(totalSeconds);
        const mins = Math.floor(total / 60);
        const secs = total % 60;
        return mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    // The bindings live here, not in the Loader's onLoaded: a Loader
    // can't satisfy a `required property`, and assigning them afterwards
    // leaves the item drawing itself once at zero before the bindings
    // land. A Component's body sees the enclosing ids either way.
    Component {
        id: nyanTrack
        NyanTrack {
            variant: Skins.seekbar
            progress: trackArea.progress
            playing: Media.isPlaying
            dragging: root.dragging
        }
    }

    Component {
        id: retroTrack
        RetroTrack {
            variant: Skins.seekbar.slice(6)
            progress: trackArea.progress
            playing: Media.isPlaying
            dragging: root.dragging
        }
    }

    // Every nyan pack is the same component with different sprites, and so is
    // every retro bar with different colours — each reads which from the
    // setting itself: "nyan-apple", "nyan:<imported key>", "retro-youtube".
    readonly property Component trackLook: {
        // Anything it doesn't know ends up as RetroTrack's own default.
        return Skins.seekbar.startsWith("nyan") ? nyanTrack : retroTrack;
    }

    // --- track area: full width -----------------------------------------
    Item {
        id: trackArea
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        height: track.item ? track.item.implicitHeight : 0

        readonly property real progress: Media.length > 0 ? Math.max(0, Math.min(1, root.displayPosition / Media.length)) : 0

        // A look that draws something wider than the track itself (the cat)
        // keeps the head away from the edges so it can't hang off. Both
        // directions of the mapping use it, so what's under the cursor is
        // what gets seeked to.
        readonly property real inset: track.item ? track.item.inset : 0

        Loader {
            id: track
            anchors.fill: parent
            sourceComponent: root.trackLook
        }

        // --- drag / click to seek, across the whole track ------------------
        MouseArea {
            id: dragArea
            anchors.fill: parent

            function positionFromX(x) {
                const usable = Math.max(1, trackArea.width - trackArea.inset * 2);
                const ratio = Math.max(0, Math.min(1, (x - trackArea.inset) / usable));
                return ratio * Media.length;
            }

            onPressed: mouse => {
                root.dragging = true;
                root.dragPosition = positionFromX(mouse.x);
            }

            onPositionChanged: mouse => {
                if (root.dragging)
                    root.dragPosition = positionFromX(mouse.x);
            }

            onReleased: mouse => {
                Media.seek(root.dragPosition);
                root.dragging = false;
            }
        }
    }

    // --- elapsed / duration, below the track's start/end points -----------
    Text {
        id: startLabel
        anchors {
            top: trackArea.bottom
            topMargin: root.labelVerticalSpacing
            left: parent.left
        }
        text: root.formatTime(root.displayPosition)
        color: MediaColors.md3.on_surface_variant
        font.pixelSize: 11
    }

    Text {
        anchors {
            top: trackArea.bottom
            topMargin: root.labelVerticalSpacing
            right: parent.right
        }
        text: root.formatTime(Media.length)
        color: MediaColors.md3.on_surface_variant
        font.pixelSize: 11
    }
}
