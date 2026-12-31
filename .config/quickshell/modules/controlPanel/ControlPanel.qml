import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.config
import qs.services
import qs.widgets

// ControlPanel
// ------------
// Caller owns `panelOpen`, same one-way contract as SidebarBase itself:
//
//   property bool controlPanelOpen: false
//
//   ControlPanelButton {
//       checked: controlPanelOpen
//       onClicked: controlPanelOpen = !controlPanelOpen
//   }
//
//   ControlPanel {
//       panelOpen: controlPanelOpen
//   }

PanelWindow {
    id: root

    property bool panelOpen: false

    // Emitted on an outside click, same never-write-to-panelOpen-directly
    // discipline DismissablePopup documents — caller decides how to react.
    signal dismissRequested

    // Full screen now (not just top/right/bottom) so there's a surface to
    // catch outside clicks on — see the two MouseAreas below.
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    // Overlay, not a strut — the bar already reserves its own space.
    exclusionMode: ExclusionMode.Ignore

    // Manually clear the bar since we're not benefiting from its
    // exclusion zone (see ExclusionMode note above).
    margins.top: Settings.barTopInset
    margins.bottom: Settings.barBottomInset

    color: "transparent"

    // MUST start unmapped. PanelWindow defaults to visible, and since this
    // window became full-screen (to catch outside clicks) a mapped-but-
    // closed instance covers the whole screen and swallows every click
    // outside the bar — the compositor hands pointer events to the topmost
    // surface over that pixel whether or not anything in it is listening.
    // Before it went full-screen the same bug only cost a 320px strip.
    visible: false

    // Exclusive only while open, same reasoning DismissablePopup documents
    // for Escape to work reliably — not grabbed while hidden so it doesn't
    // steal focus from everything else.
    WlrLayershell.keyboardFocus: panelOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Stay mapped while the close animation plays; SidebarBase.closed
    // (fired after the slide finishes) is what actually drops us.
    onPanelOpenChanged: if (panelOpen) {
        visible = true;
        focusScope.forceActiveFocus();
    }

    Item {
        id: focusScope
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.dismissRequested()
    }

    // Catches any click outside the sidebar card. Only live while actually
    // open, so it doesn't swallow clicks to the desktop during the
    // closing slide (window stays visible a bit longer than panelOpen).
    MouseArea {
        anchors.fill: parent
        enabled: root.panelOpen
        onClicked: root.dismissRequested()
    }

    // Swallows clicks on the sidebar's own blank background so they don't
    // fall through to the full-screen catcher above — same pattern
    // DismissablePopup uses for `panel`. Sits beneath sidebar (declared
    // first); sidebar's own interactive content still gets first pick.
    MouseArea {
        anchors.fill: sidebar
    }

    SidebarBase {
        id: sidebar
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: implicitWidth
        edge: Qt.RightEdge

        panelOpen: root.panelOpen
        onClosed: root.visible = false

        Flickable {
            id: topSection

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                bottom: reminders.top
                bottomMargin: 8
            }

            clip: true

            contentWidth: width
            contentHeight: column.implicitHeight

            Column {
                id: column
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: 8

                Loader {
                    width: parent.width
                    sourceComponent: Skins.gadgetVolume ? volumeGadget : volumeSlider

                    Component {
                        id: volumeGadget
                        VolumeGadget {}
                    }
                    Component {
                        id: volumeSlider
                        VolumeSlider {}
                    }
                }

                BrightnessSlider {
                    width: parent.width
                }

                WifiSection {
                    width: parent.width
                }

                NetworkUsageMeter {
                    width: parent.width
                }

                BluetoothSection {
                    width: parent.width
                }
            }
        }

        // Fills whatever's left below the four fixed slices — see
        // RemindersSection.qml for why this uses the actual list/footer
        // components rather than a step-0 placeholder rectangle.
        RemindersSection {
            id: reminders
            height: 300
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
        }
    }
}
