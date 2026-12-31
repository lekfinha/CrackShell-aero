import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.widgets
import qs.config
import qs.services

// setlist.fm addresses in, a Tidal playlist out. See services/Setlists.qml.
ColumnLayout {
    id: root

    signal dismissed

    width: 340
    spacing: 8

    Component.onCompleted: Setlists.watched = true
    Component.onDestruction: Setlists.watched = false
    Keys.onEscapePressed: root.dismissed()

    LinkField {
        id: links

        Layout.fillWidth: true
        visible: Setlists.hasKey
        enabled: !Setlists.running
        placeholder: Strings.tr("setlist.placeholder")
        action: Strings.tr("setlist.make")
        wanted: /setlist\.fm\/setlist\//
        onAccepted: text => Setlists.make(text)
    }

    // Asked only once.
    LinkField {
        Layout.fillWidth: true
        visible: !Setlists.hasKey
        placeholder: Strings.tr("setlist.key")
        action: Strings.tr("setlist.save")
        secret: true
        onAccepted: text => Setlists.setKey(text)
    }

    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        wrapMode: Text.Wrap
        color: Setlists.error ? Colors.md3.error : Colors.md3.on_surface_variant
        font.pixelSize: 11
        text: {
            if (Setlists.error)
                return Strings.tr("setlist.error." + Setlists.error);
            if (!Setlists.hasKey)
                return Strings.tr("setlist.keyHint");
            if (Setlists.loginUrl)
                return Strings.tr("setlist.login");
            if (Setlists.url)
                return Strings.tr("setlist.made").arg(Setlists.songs.length - Setlists.missing).arg(Setlists.total);
            if (Setlists.running)
                return Setlists.total ? Strings.tr("setlist.searching").arg(Setlists.songs.length).arg(Setlists.total) : Strings.tr("setlist.reading");
            return Strings.tr("setlist.hint");
        }
    }

    AeroButton {
        visible: !Setlists.hasKey
        text: Strings.tr("setlist.getKey")
        onClicked: Quickshell.execDetached(["xdg-open", "https://www.setlist.fm/settings/api"])
    }

    Text {
        Layout.fillWidth: true
        visible: Setlists.name.length > 0
        text: Setlists.name
        elide: Text.ElideRight
        color: Colors.md3.on_surface
        font.pixelSize: 13
        font.bold: true
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(260, list.contentHeight + 8)
        visible: Setlists.songs.length > 0
        radius: 3
        color: Colors.md3.surface_container_lowest
        border.width: 1
        border.color: Colors.md3.outline_variant

        ListView {
            id: list

            anchors.fill: parent
            anchors.margins: 4
            clip: true
            model: Setlists.songs.length
            onCountChanged: positionViewAtEnd()

            delegate: Item {
                id: song

                required property int index
                readonly property var entry: Setlists.songs[index] ?? ({})

                width: ListView.view.width
                height: 22

                Icon {
                    id: mark
                    anchors.verticalCenter: parent.verticalCenter
                    name: song.entry.found ? "common/circle-check" : "common/circle-x"
                    size: 14
                }

                Text {
                    anchors.left: mark.right
                    anchors.right: parent.right
                    anchors.margins: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: song.entry.found || (song.entry.title ?? "") + " \u2014 " + Strings.tr("setlist.notThere")
                    elide: Text.ElideRight
                    color: song.entry.found ? Colors.md3.on_surface : Colors.md3.on_surface_variant
                    font.pixelSize: 11
                }
            }
        }
    }

    RowLayout {
        visible: Setlists.running || Setlists.url.length > 0
        spacing: 6

        AeroButton {
            visible: Setlists.running
            text: Strings.tr("setlist.stop")
            onClicked: Setlists.stop()
        }

        AeroButton {
            visible: Setlists.url.length > 0
            primary: true
            text: Strings.tr("setlist.open")
            onClicked: {
                Quickshell.execDetached(["xdg-open", Setlists.url]);
                root.dismissed();
            }
        }

        AeroButton {
            visible: Setlists.url.length > 0
            text: Strings.tr("setlist.copy")
            onClicked: Quickshell.execDetached(["wl-copy", Setlists.url])
        }
    }
}
