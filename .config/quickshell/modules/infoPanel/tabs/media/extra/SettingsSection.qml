import QtQuick
import qs.config
import qs.services
import qs.widgets

// One titled group of choices in the media settings popup: a heading and a
// list of name/note rows, one of them selected.
//
// `current` and `choose` are passed in rather than a settings key being
// written here, so a section never has to know which setting it is
// editing — and the popup stays a list of sections.
Column {
    id: section

    required property string title
    // [{ key, name, note, removable? }]
    required property var entries
    required property string current
    required property var choose
    // Called with the key of a removable entry when its cross is pressed.
    property var remove: null

    spacing: 4

    Text {
        text: section.title
        font.bold: true
        font.pixelSize: 13
        color: MediaColors.md3.on_surface
        topPadding: 6
        bottomPadding: 4
    }

    Repeater {
        model: section.entries

        delegate: Gloss {
            id: entry

            required property var modelData

            readonly property bool selected: section.current === entry.modelData.key

            width: section.width
            height: 42
            radius: 6
            color: entry.selected ? MediaColors.md3.primary_container : (entryArea.containsMouse ? MediaColors.md3.surface_container_high : "transparent")

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }

            Column {
                anchors {
                    left: parent.left
                    leftMargin: 10
                    right: parent.right
                    rightMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                spacing: 1

                Text {
                    width: parent.width
                    text: entry.modelData.name
                    font.pixelSize: 12
                    color: entry.selected ? MediaColors.md3.on_primary_container : MediaColors.md3.on_surface
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: entry.modelData.note
                    font.pixelSize: 11
                    color: entry.selected ? MediaColors.md3.on_primary_container : MediaColors.md3.on_surface_variant
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: entryArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: section.choose(entry.modelData.key)
            }

            PanelIconButton {
                visible: entry.modelData.removable ?? false
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                palette: MediaColors.md3
                iconName: "common/x"
                iconSize: 14
                padding: 5
                onClicked: section.remove(entry.modelData.key)
            }
        }
    }
}
