import QtQuick
import QtQuick.Layouts

import qs.widgets
import qs.config
import qs.services

// YouTube addresses in, Markdown files out. See services/Transcripts.qml.
ColumnLayout {
    id: root

    signal dismissed

    width: 340
    spacing: 8

    Component.onCompleted: Transcripts.watched = true
    Component.onDestruction: Transcripts.watched = false
    Keys.onEscapePressed: root.dismissed()

    LinkField {
        id: links

        Layout.fillWidth: true
        placeholder: Strings.tr("transcript.placeholder")
        action: Strings.tr("transcript.make")
        wanted: /youtube\.com\/(watch|shorts|live)|youtu\.be\//
        onAccepted: text => {
            Transcripts.add(text);
            links.text = "";
        }
    }

    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Colors.md3.on_surface_variant
        font.pixelSize: 11
        text: Transcripts.running ? Strings.tr("transcript.running").arg(Transcripts.waiting.length + 1) : Strings.tr("transcript.hint")
    }

    Repeater {
        model: Math.min(5, Transcripts.done.length)

        Gloss {
            id: row

            required property int index
            readonly property var entry: Transcripts.done[index] ?? ({})

            Layout.fillWidth: true
            implicitHeight: 40
            radius: 5
            color: Colors.md3.surface_container

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: buttons.left
                anchors.margins: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: row.entry.title ?? ""
                    elide: Text.ElideRight
                    color: Colors.md3.on_surface
                    font.pixelSize: 12
                }

                Text {
                    Layout.fillWidth: true
                    text: row.entry.error ? Strings.tr("transcript.error." + row.entry.error) : Strings.tr("transcript.words").arg(row.entry.words ?? 0)
                    elide: Text.ElideRight
                    color: row.entry.error ? Colors.md3.error : Colors.md3.on_surface_variant
                    font.pixelSize: 10
                }
            }

            Row {
                id: buttons

                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                visible: !row.entry.error
                spacing: 4

                AeroButton {
                    text: Strings.tr("transcript.open")
                    onClicked: {
                        Transcripts.open(row.entry);
                        root.dismissed();
                    }
                }

                AeroButton {
                    text: Strings.tr("transcript.copy")
                    onClicked: Transcripts.copy(row.entry)
                }
            }
        }
    }

    AeroButton {
        iconName: "common/folder-open"
        text: Strings.tr("transcript.openFolder")
        onClicked: {
            Transcripts.openFolder();
            root.dismissed();
        }
    }
}
