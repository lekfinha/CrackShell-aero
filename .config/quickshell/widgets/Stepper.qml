import QtQuick
import QtQuick.Layouts
import qs.config

// − value + . Doesn't own the value: it reports where the user asked to go
// and the caller writes it back through Settings, so the displayed number is
// always the persisted one rather than a local copy that can drift.
RowLayout {
    id: root

    property int value: 0
    property int step: 1
    property int minimum: 1
    property int maximum: 999
    property string suffix: ""

    signal changed(int value)

    spacing: 6

    component Nudge: Gloss {
        property string glyph: ""
        signal clicked

        implicitWidth: 28
        implicitHeight: 28
        radius: 6
        color: nudgeArea.containsMouse ? Colors.md3.surface_container_highest : Colors.md3.surface_container_high

        Text {
            anchors.centerIn: parent
            text: parent.glyph
            color: Colors.md3.on_surface
            font.pixelSize: 14
        }

        MouseArea {
            id: nudgeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    Nudge {
        glyph: "−"
        onClicked: root.changed(Math.max(root.minimum, root.value - root.step))
    }

    Text {
        Layout.fillWidth: true
        text: root.value + root.suffix
        color: Colors.md3.on_surface
        font.pixelSize: 13
        horizontalAlignment: Text.AlignHCenter
    }

    Nudge {
        glyph: "+"
        onClicked: root.changed(Math.min(root.maximum, root.value + root.step))
    }
}
