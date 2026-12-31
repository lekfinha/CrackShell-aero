import QtQuick
import Quickshell
import qs.config
import qs.services

// Top-level bar window. On the edge bar.position names, sized/margined/rounded
// entirely from config. Buttons are declared here only as ordered id lists;
// ButtonRegistry.qml (shared by all three sections) resolves each id to its
// real component, or a placeholder pill if that component doesn't exist yet.
//
// Instantiated once per screen by shell.qml's Variants, hence modelData:
// without an explicit `screen` the compositor places the window on a single
// output, which is why a bare instance only ever showed up on one monitor.
PanelWindow {
    id: root

    required property var modelData

    // How a popup recognises it was opened from the bar.
    readonly property bool isBar: true

    screen: modelData

    // Per-screen opt-out, persisted in config.json (bar.hiddenScreens) and
    // toggled from DisplaysOverlay or its keybind.
    visible: !Displays.barHiddenOn(modelData.name)

    anchors {
        top: !Settings.barAtBottom
        bottom: Settings.barAtBottom
        left: true
        right: true
    }

    margins {
        top: Settings.barAtBottom ? 0 : Settings.bar.margin
        bottom: Settings.barAtBottom ? Settings.bar.margin : 0
        left: Settings.bar.margin
        right: Settings.bar.margin
    }

    implicitHeight: Settings.bar.height
    color: "transparent"

    // Reserve space for the bar itself plus the gap above it so other
    // windows/layer-shell surfaces don't slide underneath it.
    exclusiveZone: implicitHeight + Settings.bar.margin

    // Ordered id lists — the only thing that needs to change to reorder,
    // add, or move a button between sections. Ids are resolved against
    // ButtonRegistry.componentMap by each section.
    readonly property var leftButtons: ["distro", "feeds", "systemStats", "workspaces"]
    readonly property var middleButtons: ["wallpaper", "media", "about", "time", "weather"]
    readonly property var rightButtons: ["sharing", "recording", "tray", "miscApps", "controlPanel", "notifications", "power"]

    // ---- Aero glass ----------------------------------------------------
    //
    // The hue is taken from the generated theme, so the bar re-tints with
    // every wallpaper, while the translucency and the highlight stay fixed.
    // That split is what the original Aero did too: one glass treatment,
    // recoloured per desktop.
    //
    // The blur itself is NOT here — a layer-shell surface can't blur what's
    // behind it. Hyprland does that, via the `blur-quickshell` layer rule in
    // config/rules.lua. Without that rule this is just tinted glass with the
    // wallpaper showing through unblurred.
    readonly property color glassTint: Colors.md3.surface_container
    readonly property real glassAlpha: Settings.bar.glassOpacity ?? 0.55

    function glass(base, alphaScale) {
        return Qt.rgba(base.r, base.g, base.b, root.glassAlpha * (alphaScale ?? 1));
    }

    Rectangle {
        id: background

        anchors.fill: parent
        radius: Settings.bar.radius

        readonly property color upper: Qt.lighter(root.glassTint, 1.45)
        readonly property color lower: Qt.darker(root.glassTint, 1.1)

        // Hard split at the halfway mark rather than a smooth fade — the
        // two-tone band is what reads as a Vista/7 surface instead of a
        // generic gradient.
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.glass(background.upper, 1.0)
            }
            GradientStop {
                position: 0.499
                color: root.glass(background.upper, 0.88)
            }
            GradientStop {
                position: 0.5
                color: root.glass(background.lower, 1.0)
            }
            GradientStop {
                position: 1.0
                color: root.glass(background.lower, 0.95)
            }
        }

        // Specular hairline along the top edge, and a darker one at the
        // bottom so the bar reads as a pane with thickness.
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: parent.radius / 2
            height: 1
            color: Qt.rgba(1, 1, 1, 0.38)
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: parent.radius / 2
            height: 1
            color: Qt.rgba(0, 0, 0, 0.22)
        }
    }

    LeftSection {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        model: root.leftButtons
    }

    // A plain Item spanning the full bar width, purely so MiddleSection's
    // `parent.width` (used to compute its centerOn offset) is unambiguous:
    // the true full bar width, not whatever width MiddleSection's Row
    // happens to have itself. anchors.fill here is safe from the
    // horizontal-centering fight anchors.centerIn would otherwise cause,
    // since MiddleSection now positions its own `x` explicitly.
    Item {
        id: middleAnchor
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right

        MiddleSection {
            anchors.verticalCenter: parent.verticalCenter
            model: root.middleButtons
            // Set to the id of a button in middleButtons (e.g. "time") to
            // anchor the bar's true center on that button specifically,
            // rather than the row's overall midpoint. Leave empty to
            // center the row as a whole.
            centerOn: "about"
        }
    }

    RightSection {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        model: root.rightButtons
    }
}
