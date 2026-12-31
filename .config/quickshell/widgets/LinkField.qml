import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io

import qs.config
import qs.widgets

// A field for an address and the button that does something with it. Arrives
// with whatever is in the clipboard, if that is one of the addresses it wants.
RowLayout {
    id: root

    property alias text: input.text
    property string placeholder: ""
    property string action: ""
    property var wanted: null // RegExp
    property bool secret: false

    signal accepted(string text)

    spacing: 6

    function submit() {
        if (input.text.trim())
            root.accepted(input.text.trim());
    }

    Component.onCompleted: input.forceActiveFocus()

    TextField {
        id: input

        Layout.fillWidth: true
        implicitHeight: 28
        placeholderText: root.placeholder
        placeholderTextColor: Colors.md3.outline
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        color: Colors.md3.on_surface
        font.pixelSize: 12
        selectByMouse: true
        onAccepted: root.submit()

        background: Rectangle {
            radius: 3
            color: Colors.md3.surface_container_lowest
            border.width: 1
            border.color: input.activeFocus ? Colors.md3.primary : Colors.md3.outline_variant
        }
    }

    AeroButton {
        text: root.action
        onClicked: root.submit()
    }

    Process {
        running: root.wanted !== null
        command: ["wl-paste", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: if (!input.text && text.length < 2000 && root.wanted.test(text))
                input.text = text.trim().replace(/\s+/g, " ")
        }
    }
}
