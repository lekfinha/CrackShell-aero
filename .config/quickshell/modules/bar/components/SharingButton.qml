import QtQuick

import qs.config
import qs.services
import qs.widgets

// Only there while the screen is being shared, so that it isn't forgotten.
// Clicking it lets notifications through again; nobody else sees them.
BarButtonBase {
    id: root

    visible: Sharing.active
    tooltipText: Strings.tr("sharing.on") + "\n" + Strings.tr(Notifications.silentMode ? "sharing.quiet" : "sharing.private")
    onClicked: Notifications.toggleSilent()

    Icon {
        name: "common/monitor"
        size: 16

        // The red light of a camera that is on.
        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: -3
            width: 9
            height: 9
            radius: 4.5
            border.color: "#7a0000"
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#ffb0a0"
                }
                GradientStop {
                    position: 0.5
                    color: "#f02a1a"
                }
                GradientStop {
                    position: 1
                    color: "#b00c00"
                }
            }

            SequentialAnimation on opacity {
                running: Sharing.active
                loops: Animation.Infinite
                NumberAnimation {
                    to: 0.35
                    duration: 900
                }
                NumberAnimation {
                    to: 1
                    duration: 900
                }
            }
        }
    }
}
