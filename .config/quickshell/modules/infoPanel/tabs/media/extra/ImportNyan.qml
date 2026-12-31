import QtQuick
import qs.config
import qs.widgets
import qs.services

// Bring in a Nyan pack: the zip's address (or a path to one already
// downloaded), what to call it, and a line about it. Folded to one button
// until it's wanted.
Column {
    id: root

    property bool open: false

    spacing: 6

    function submit() {
        if (address.text.trim() && title.text.trim())
            NyanPacks.add(address.text.trim(), title.text.trim(), note.text.trim());
    }

    // Wear what was just imported — it's what the person came for.
    Connections {
        target: NyanPacks
        function onImported(key) {
            Settings.media.seekbar = "nyan:" + key;
            address.text = "";
            title.text = "";
            note.text = "";
            root.open = false;
        }
    }

    Button {
        visible: !root.open
        text: Strings.tr("nyan.import")
        onClicked: {
            root.open = true;
            address.forceActiveFocus();
        }
    }

    Line {
        id: address
        visible: root.open
        hint: Strings.tr("nyan.address")
        KeyNavigation.tab: title
    }

    Line {
        id: title
        visible: root.open
        hint: Strings.tr("nyan.name")
        KeyNavigation.tab: note
    }

    Line {
        id: note
        visible: root.open
        hint: Strings.tr("nyan.note")
        KeyNavigation.tab: address
    }

    Button {
        visible: root.open
        enabled: !NyanPacks.busy && address.text.trim().length > 0 && title.text.trim().length > 0
        text: NyanPacks.busy ? Strings.tr("nyan.working") : Strings.tr("nyan.add")
        onClicked: root.submit()
    }

    Text {
        visible: root.open && !NyanPacks.busy && NyanPacks.outcome.length > 0 && NyanPacks.outcome !== "ok"
        width: root.width
        wrapMode: Text.Wrap
        text: Strings.tr("nyan.error." + NyanPacks.outcome)
        color: MediaColors.md3.error
        font.pixelSize: 11
    }

    component Line: Rectangle {
        id: line

        property alias text: input.text
        property string hint: ""

        width: root.width
        height: 28
        radius: 6
        color: MediaColors.md3.surface_container_high
        border.width: 1
        border.color: input.activeFocus ? MediaColors.md3.primary : MediaColors.md3.outline_variant

        // Focus handed to the row belongs to the field inside it.
        onActiveFocusChanged: if (activeFocus)
            input.forceActiveFocus()

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            color: MediaColors.md3.on_surface
            font.pixelSize: 12
            KeyNavigation.tab: line.KeyNavigation.tab
            Keys.onReturnPressed: root.submit()
            Keys.onEnterPressed: root.submit()

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text.length === 0
                text: line.hint
                color: MediaColors.md3.on_surface_variant
                font.pixelSize: 12
            }
        }
    }

    component Button: Gloss {
        id: button

        property alias text: label.text
        signal clicked

        width: root.width
        height: 28
        radius: 6
        opacity: enabled ? 1 : 0.5
        color: area.containsMouse ? MediaColors.md3.surface_container_highest : MediaColors.md3.surface_container_high

        Text {
            id: label
            anchors.centerIn: parent
            color: MediaColors.md3.on_surface
            font.pixelSize: 12
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}
