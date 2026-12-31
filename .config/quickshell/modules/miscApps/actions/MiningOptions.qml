pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.widgets
import qs.config
import qs.services

// Club Penguin Journey's mine, on its own. See services/Mining.qml.
ColumnLayout {
    id: root

    signal escapePressed
    signal pickRequested
    signal startRequested

    width: 260
    spacing: 8
    focus: true
    Keys.onEscapePressed: root.escapePressed()

    AnimatedImage {
        visible: Skins.has("media/mining.gif")
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredHeight: 130
        Layout.preferredWidth: 124
        fillMode: Image.PreserveAspectFit
        source: Skins.has("media/mining.gif") ? Quickshell.shellDir + "/assets/icons/media/mining.gif" : ""
        // Works when it works.
        playing: Mining.running && Mining.state !== "hidden"
    }

    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: Mining.error ? Colors.md3.error : Colors.md3.on_surface
        font.pixelSize: 13
        text: {
            if (Mining.error)
                return Strings.tr("mining.error." + Mining.error);
            if (Mining.running)
                return Strings.tr("mining.state." + Mining.state) + (Mining.remaining ? " · " + Mining.remaining + " s" : "");
            return Strings.tr(Mining.hasArea ? "mining.ready" : "mining.hint");
        }
    }

    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        visible: Mining.running && Mining.cycle > 0
        color: Colors.md3.on_surface_variant
        font.pixelSize: 11
        text: Strings.tr("mining.cycle").arg(Mining.cycle)
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 6

        AeroButton {
            visible: !Mining.running
            text: Strings.tr(Mining.hasArea ? "mining.areaChange" : "mining.area")
            primary: !Mining.hasArea
            onClicked: root.pickRequested()
        }

        AeroButton {
            visible: Mining.hasArea
            primary: !Mining.running
            text: Strings.tr(Mining.running ? "mining.stop" : "mining.start")
            onClicked: Mining.running ? Mining.stop() : root.startRequested()
        }
    }

    Text {
        Layout.alignment: Qt.AlignHCenter
        visible: Mining.hasArea && !Mining.running
        color: Colors.md3.on_surface_variant
        font.pixelSize: 11
        text: Strings.tr("mining.areaIs").arg(Mining.areaText)
    }

    Repeater {
        // Changing them halfway would do nothing until the next start.
        model: Mining.running ? [] : [["walk", 1, 60], ["mine", 5, 900], ["jitter", 0, 60]]

        RowLayout {
            id: row

            required property var modelData

            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                text: Strings.tr("mining." + row.modelData[0])
                color: Colors.md3.on_surface_variant
                font.pixelSize: 11
            }

            Stepper {
                Layout.preferredWidth: 124
                Layout.fillWidth: false
                value: Settings.mining[row.modelData[0]]
                step: row.modelData[0] === "mine" ? 5 : 1
                minimum: row.modelData[1]
                maximum: row.modelData[2]
                suffix: " s"
                onChanged: v => Settings.mining[row.modelData[0]] = v
            }
        }
    }
}
