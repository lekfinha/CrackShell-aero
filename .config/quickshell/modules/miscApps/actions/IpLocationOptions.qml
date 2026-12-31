pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.widgets
import qs.config
import qs.services

// IpLocationOptions
// -----------------
// Shows what the public internet sees of an address: this machine's when
// the field is left empty, or any address pasted into it. Deliberately
// does nothing until the button is pressed or Enter is hit — see
// IpLocation.qml.
Column {
    id: root

    width: 260
    spacing: 8

    readonly property string address: addressInput.text.trim()
    // Empty is legal (it means "mine"); anything else has to look like an
    // address before the button will fire.
    readonly property bool canLookup: root.address.length === 0 || IpLocation.looksLikeAddress(root.address)

    Rectangle {
        width: root.width
        height: 34
        radius: 8
        color: Colors.md3.surface_container_high
        border.color: addressInput.activeFocus ? Colors.md3.primary : Colors.md3.outline_variant
        border.width: 1

        TextInput {
            id: addressInput

            anchors.fill: parent
            anchors.margins: 10
            verticalAlignment: TextInput.AlignVCenter
            color: Colors.md3.on_surface
            font.pixelSize: 12
            clip: true
            selectByMouse: true

            // Enter is the second way in, and it goes through the same
            // guard as the button rather than firing on anything typed.
            Keys.onReturnPressed: if (root.canLookup && !IpLocation.loading)
                IpLocation.lookup(root.address)
            Keys.onEnterPressed: if (root.canLookup && !IpLocation.loading)
                IpLocation.lookup(root.address)

            // Plain TextInput has no placeholderText, so this is the hint.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: addressInput.text.length === 0
                text: Strings.tr("ip.placeholder")
                color: Colors.md3.on_surface_variant
                font.pixelSize: 12
            }
        }
    }

    Gloss {
        id: lookupButton
        width: root.width
        height: 32
        radius: 16
        color: !root.canLookup ? Colors.md3.surface_container_low : lookupArea.containsMouse ? Colors.md3.surface_container_high : Colors.md3.surface_container

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        Text {
            anchors.centerIn: parent
            text: IpLocation.loading ? Strings.tr("ip.looking") : root.address.length > 0 ? Strings.tr("ip.lookupOther") : Strings.tr("ip.lookup")
            color: root.canLookup ? Colors.md3.on_surface : Colors.md3.on_surface_variant
            font.pixelSize: 12
        }

        MouseArea {
            id: lookupArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !IpLocation.loading && root.canLookup
            onClicked: IpLocation.lookup(root.address)
        }
    }

    Text {
        width: root.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Colors.md3.on_surface_variant
        // Also shown over a good result when the field has gone bad, so a
        // press that deliberately does nothing still says why.
        visible: !IpLocation.hasResult || IpLocation.errorMessage.length > 0 || !root.canLookup
        // The API's own explanation ("Invalid IP address") says more than
        // our generic failure line, so it is shown as given.
        text: IpLocation.errorMessage.length > 0 ? Strings.tr("ip.failed") + ": " + IpLocation.errorMessage : !root.canLookup ? Strings.tr("ip.invalid") : Strings.tr("ip.prompt")
    }

    // --- result ------------------------------------------------------------
    Gloss {
        width: root.width
        radius: 16
        color: Colors.md3.surface_container
        visible: IpLocation.hasResult
        implicitHeight: resultColumn.implicitHeight + 20

        Column {
            id: resultColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 6

            Field {
                label: Strings.tr("ip.address")
                value: IpLocation.ip
            }

            Field {
                label: Strings.tr("ip.place")
                value: IpLocation.place
            }

            Field {
                label: Strings.tr("ip.isp")
                value: IpLocation.org
            }

            Field {
                label: Strings.tr("ip.timezone")
                value: IpLocation.timezone
            }

            Field {
                label: Strings.tr("ip.coords")
                value: IpLocation.latitude.toFixed(4) + ", " + IpLocation.longitude.toFixed(4)
            }
        }
    }

    Gloss {
        width: root.width
        height: 30
        radius: 15
        visible: IpLocation.hasResult
        color: copyArea.containsMouse ? Colors.md3.surface_container_high : Colors.md3.surface_container

        Text {
            anchors.centerIn: parent
            text: Strings.tr("ip.copy")
            color: Colors.md3.on_surface
            font.pixelSize: 12
        }

        MouseArea {
            id: copyArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            // wl-copy with the address as an argv entry, same as the
            // launcher's copy action — no shell, so nothing to quote.
            onClicked: Quickshell.execDetached(["wl-copy", IpLocation.ip])
        }
    }

    component Field: Row {
        id: field

        property string label: ""
        property string value: ""

        visible: field.value.length > 0
        spacing: 6

        Text {
            width: 70
            text: field.label
            color: Colors.md3.on_surface_variant
            font.pixelSize: 11
        }

        Text {
            width: 154
            text: field.value
            color: Colors.md3.on_surface
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }
}
