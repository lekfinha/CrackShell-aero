import QtQuick
import QtQuick.Layouts

import qs.config
import qs.modules.infoPanel
import qs.services
import qs.widgets

// The wallpaper tab's own settings, hanging off the gear in the footer's
// right corner.
//
// These two numbers used to sit in the global Preferences popup, which was
// the wrong home: they only affect this tab's subject. Preferences keeps
// what's genuinely shell-wide.
//
// Unlike PreferencesPopup this uses DismissablePopup's own `target`/`edge`
// placement — the gear is in the middle of the panel rather than its corner,
// so the built-in centre-and-clamp lands it correctly without custom math.
DismissablePopup {
    id: root

    property real contentWidth: 280
    readonly property bool slideshow: Settings.wallpaper.slideshow ?? true

    edge: Qt.TopEdge
    edgeMargin: 6

    ColumnLayout {
        width: root.contentWidth
        spacing: 10

        Text {
            text: Strings.tr("wall.settings")
            color: Colors.md3.primary
            font.pixelSize: 13
            font.bold: true
        }

        AeroTabs {
            Layout.fillWidth: true
            options: [
                {
                    value: false,
                    label: Strings.tr("wall.fixed")
                },
                {
                    value: true,
                    label: Strings.tr("wall.slideshow")
                }
            ]
            value: root.slideshow
            onSelected: newValue => Settings.wallpaper.slideshow = newValue
        }

        Text {
            Layout.fillWidth: true
            text: (root.slideshow ? Wallpaper.directory + (Settings.wallpaper.rotateFolder ? "/" + Settings.wallpaper.rotateFolder : "") : Wallpaper.currentWallpaper).replace(/^\/home\/[^\/]+/, "~")
            color: Colors.md3.on_surface_variant
            font.pixelSize: 12
            elide: Text.ElideLeft
        }

        AeroButton {
            Layout.fillWidth: true
            iconName: root.slideshow ? "common/folder-open" : "common/wallpaper"
            text: Strings.tr(root.slideshow ? "wall.pickFolder" : "wall.pickImage") + "..."
            onClicked: {
                // The panel would sit on top of the file chooser.
                root.dismissRequested();
                InfoPanel.close();
                if (root.slideshow)
                    Wallpaper.pickFolder();
                else
                    Wallpaper.pickImage();
            }
        }

        Field {
            visible: root.slideshow
            label: Strings.tr("prefs.rotate")

            Stepper {
                Layout.fillWidth: true
                value: Settings.wallpaper.rotateSeconds ?? 10
                step: 5
                minimum: 5
                maximum: 3600
                suffix: " s"
                onChanged: v => Settings.wallpaper.rotateSeconds = v
            }
        }

        Field {
            visible: root.slideshow
            // How many wallpaper changes go by between re-themes. 1 is
            // every one of them, which also means a full Hyprland config
            // reload every time the wallpaper moves.
            label: Strings.tr("prefs.recolor")

            Stepper {
                Layout.fillWidth: true
                value: Settings.wallpaper.recolorEvery ?? 1
                minimum: 1
                maximum: 100
                onChanged: v => Settings.wallpaper.recolorEvery = v
            }
        }
    }
}
