import QtQuick

import qs.config
import qs.services
import qs.widgets
import ".."

// The lyrics as a panel of their own, hanging off the left edge of the
// media card rather than inside it: the card is already a cover, a head
// or a set of controls over a visualisation, and the words need a column,
// not a corner.
//
// Positioned by hand for the same reason PreferencesPopup is —
// AnchoredPopup puts a popup to the right of its trigger, and this one
// belongs on the other side of the whole tab.
DismissablePopup {
    id: root

    property Item anchorItem: null
    property real gap: 10
    property real contentWidth: 260
    property real contentHeight: 380

    property real cachedX: 0
    property real cachedY: 0

    // Mapped through the anchor's own window rather than this popup's:
    // on the frame `open` flips, this popup's window doesn't exist yet,
    // so panel.QsWindow is undefined and the mapping throws — which left
    // the panel sitting in the screen's top-left corner. Both windows
    // cover the whole screen, so one's coordinates are the other's.
    function reposition() {
        if (!root.open || !root.anchorItem)
            return;
        const topLeft = root.anchorItem.mapToItem(null, 0, 0);
        root.cachedX = topLeft.x - panel.implicitWidth - root.gap;
        root.cachedY = topLeft.y;
    }

    onOpenChanged: if (open)
        Qt.callLater(root.reposition)

    contentX: cachedX
    contentY: cachedY

    panelColor: MediaColors.md3.surface
    panelBorderColor: MediaColors.md3.outline_variant

    Item {
        implicitWidth: root.contentWidth
        implicitHeight: root.contentHeight

        Column {
            id: header

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 10
            }
            spacing: 2

            Text {
                text: Strings.tr("lyrics.title")
                color: MediaColors.md3.primary
                font.pixelSize: 13
                font.bold: true
            }

            Text {
                width: parent.width
                visible: Lyrics.available
                text: Lyrics.synced ? Strings.tr("lyrics.synced") : Strings.tr("lyrics.plain")
                color: MediaColors.md3.on_surface_variant
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }

        // Other versions of the same song.
        Row {
            anchors {
                right: parent.right
                top: parent.top
                margins: 8
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: Lyrics.versions.length > 0
                text: (Lyrics.version + 1) + "/" + Lyrics.versions.length
                color: MediaColors.md3.on_surface_variant
                font.pixelSize: 10
            }
            PanelIconButton {
                id: other
                palette: MediaColors.md3
                iconName: "media/next"
                iconSize: 16
                padding: 5
                onClicked: Lyrics.stepVersion(1)
            }
        }
        Tooltip {
            target: other
            text: Strings.tr("lyrics.other")
        }

        LyricsPanel {
            anchors {
                left: parent.left
                right: parent.right
                top: header.bottom
                bottom: parent.bottom
                topMargin: 6
                bottomMargin: 6
            }
        }
    }
}
