import QtQuick
import Quickshell
import qs.config
import qs.widgets

// Shell info section of the About tab: logo, name, website
// link, and docs/github chips. All data is hardcoded for now. LinkChip is
// a neighboring file in this same folder, auto-imported by QML.
Item {
    id: root

    // ---- Shell info (hardcoded) -------------------------------------------
    // All links point at the same repo for now since docs don't exist yet —
    // update shellDocsUrl once there's somewhere real for it to point.

    readonly property string shellName: "CrackShell Aero"
    readonly property string shellWebsite: "https://github.com/CaldeCrack/CrackShell"
    readonly property string shellDocsUrl: "https://github.com/CaldeCrack/CrackShell"
    readonly property string shellGithubUrl: "https://github.com/CaldeCrack/CrackShell"

    GlassPane {
        anchors.fill: parent
        radius: 16
        tint: Colors.md3.surface_container
        glassOpacity: Aero.cardOpacity
        border.color: Colors.md3.primary
    }

    Row {
        id: contentRow
        anchors.fill: parent
        anchors.margins: 12
        spacing: 16

        // Sized to the card rather than fixed at 160: the old pair
        // forced a 160px logo into a card that may be shorter and it spilled over
        // the sections above and below.
        Image {
            id: shellLogo
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(160, parent.height)
            height: width
            source: Quickshell.shellDir + "/assets/icons/logo.png"
            sourceSize: Qt.size(512, 512)
            fillMode: Image.PreserveAspectFit
            mipmap: true
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - shellLogo.width - parent.spacing
            // Was 36. The card lost height when Preferences joined the
            // column, and this gap alone pushed the title out of the top of
            // it. Tightening the stack is what makes the content fit; the
            // logo beside it is already sized to the card.
            spacing: 12

            Text {
                text: root.shellName
                color: Colors.md3.on_surface
                font.pixelSize: 24
                font.bold: true
            }

            Column {
                width: parent.width
                spacing: 10

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: root.shellWebsite
                    color: Colors.md3.primary
                    font.pixelSize: 14
                    font.underline: shellWebsiteMouse.containsMouse

                    MouseArea {
                        id: shellWebsiteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.openUrlExternally(root.shellWebsite)
                    }
                }

                Row {
                    spacing: 4

                    LinkChip {
                        label: "   Docs"
                        url: root.shellDocsUrl
                    }

                    LinkChip {
                        label: "   GitHub"
                        url: root.shellGithubUrl
                    }
                }
            }
        }
    }
}
