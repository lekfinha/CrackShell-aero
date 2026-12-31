import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.widgets
import qs.config

// Left section of the About tab: circular profile picture, username,
// uptime, and window manager. Fills whatever size AboutTab gives it.
Item {
    id: root

    GlassPane {
        anchors.fill: parent
        radius: 16
        tint: Colors.md3.surface_container
        glassOpacity: Aero.cardOpacity
        border.color: Colors.md3.primary
    }

    // ---- Uptime (`uptime -p`) -------------------------------------------
    // Runs once per instantiation — this component is destroyed/recreated
    // each time the About tab is left/reopened, since InfoPanel loads it
    // behind a Loader tied to the selected tab.

    property string uptimeText: "…"

    Process {
        id: uptimeProc
        command: ["uptime", "-p"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.uptimeText = text.trim()
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 12

        // Was a circle cut out of the photo with a MultiEffect mask. Now
        // it's the photo inside one of the Account User Picture frames,
        // which is what Vista and 7 actually did — and which is why the
        // frame has to know where its own hole is. FramedPicture reads that
        // per frame; "none" gives back a plain square.
        FramedPicture {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 180
            source: Settings.general.profilePicture
            radius: 12
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Quickshell.env("USER")
            color: Colors.md3.on_surface
            font.pixelSize: 28
            font.bold: true
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Icon {
                id: uptimeIcon
                anchors.verticalCenter: parent.verticalCenter
                name: "common/clock"
                size: 14
                color: Colors.md3.on_surface_variant
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.uptimeText
                color: Colors.md3.on_surface_variant
                font.pixelSize: 14
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Icon {
                id: wmIcon
                anchors.verticalCenter: parent.verticalCenter
                name: "common/wm"
                size: 14
                color: Colors.md3.on_surface_variant
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "WM: " + Quickshell.env("XDG_CURRENT_DESKTOP")
                color: Colors.md3.on_surface_variant
                font.pixelSize: 14
            }
        }
    }
}
