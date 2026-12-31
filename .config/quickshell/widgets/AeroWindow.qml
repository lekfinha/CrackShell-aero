import QtQuick
import Quickshell
import Qt5Compat.GraphicalEffects

import qs.config

// A real window (it floats, moves and stacks like any program's) in Windows 7
// clothes: glass frame, the title over its white glow, the red close button.
//
// Hyprland blurs what is behind it because the frame is translucent, and
// floats it by class — both in hypr/config/rules.lua.
//
// Never hides itself: it emits dismissed() and the owner lets go of it.
FloatingWindow {
    id: root

    default property alias content: page.data
    property string iconName: ""
    property color tint: Colors.md3.primary_container

    signal dismissed

    color: "transparent"
    // What SUPER+C and the like do.
    onClosed: root.dismissed()

    GlassPane {
        anchors.fill: parent
        tint: root.tint
        glassOpacity: 0.62
        glossHeight: 0.12

        MouseArea {
            width: parent.width
            height: page.y
            onPressed: root.startSystemMove()
            onDoubleClicked: root.maximize()
        }

        Icon {
            id: icon
            x: 10
            y: 9
            size: 16
            name: root.iconName
        }

        Text {
            id: caption
            x: icon.x + 24
            anchors.verticalCenter: icon.verticalCenter
            text: root.title
            color: "#0a0f14"
            font.pixelSize: 12
            visible: false
        }

        Glow {
            anchors.fill: caption
            source: caption
            radius: 11
            samples: 23
            spread: 0.55
            color: "#d8ffffff"
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 7
            y: 0

            CaptionButton {
                glyph: root._maximized ? "❐" : "☐"
                bottomLeftRadius: 5
                onClicked: root.maximize()
            }

            CaptionButton {
                width: 47
                glyph: "✕"
                closes: true
                bottomRightRadius: 5
                onClicked: root.dismissed()
            }
        }

        // The page, set into the glass: a dark line outside, a lit one in.
        Rectangle {
            id: well
            anchors.fill: page
            anchors.margins: -1
            color: Colors.md3.surface_container_low
            border.width: 1
            border.color: "#a0000000"

            Rectangle {
                anchors.fill: parent
                anchors.margins: -1
                color: "transparent"
                border.width: 1
                border.color: "#50ffffff"
            }
        }

        Item {
            id: page
            anchors.fill: parent
            anchors.margins: 9
            anchors.topMargin: 33
        }

        MouseArea {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 12
            height: 12
            cursorShape: Qt.SizeFDiagCursor
            onPressed: root.startSystemResize(Edges.Right | Edges.Bottom)
        }
    }

    // Asked of Hyprland rather than of the window, because this setup
    // ignores maximize requests from clients (rules.lua).
    property bool _maximized: false
    function maximize() {
        root._maximized = !root._maximized;
        Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.window.fullscreen({ mode = "maximized" })']);
    }

    component CaptionButton: Rectangle {
        id: button

        property string glyph: ""
        property bool closes: false
        signal clicked

        width: 29
        height: 20
        border.width: 1
        border.color: "#90101820"
        gradient: Gradient {
            GradientStop {
                position: 0
                color: button.closes ? (hover.containsMouse ? "#f5a08c" : "#d8a08f") : (hover.containsMouse ? "#c8e6f8ff" : "#70ffffff")
            }
            GradientStop {
                position: 0.48
                color: button.closes ? (hover.containsMouse ? "#e4604a" : "#bd5a45") : (hover.containsMouse ? "#a08fd0f5" : "#38ffffff")
            }
            GradientStop {
                position: 0.5
                color: button.closes ? (hover.containsMouse ? "#c8230c" : "#982b14") : (hover.containsMouse ? "#a03aa8e8" : "#18000000")
            }
            GradientStop {
                position: 1
                color: button.closes ? (hover.containsMouse ? "#ff9a5c" : "#c4684a") : (hover.containsMouse ? "#c07fe0ff" : "#28ffffff")
            }
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            color: "white"
            style: Text.Outline
            styleColor: "#90000000"
            font.pixelSize: 11
            font.bold: true
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
        }
    }
}
