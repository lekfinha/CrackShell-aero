import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

import qs.config
import qs.services
import qs.widgets
import qs.modules.infoPanel
import qs.modules.windows

// Everything shell-wide, in one place reachable from any tab: the corner
// button on the panel's tab bar.
//
// "Shell-wide" is the whole test. The two wallpaper numbers that used to be
// here moved to the wallpaper tab's own gear — they configure one tab's
// subject, so they belong next to it.
//
// This used to be a card on the About tab, which meant global settings
// lived inside one tab and had to fit whatever height that tab could
// spare — the distro and shell cards underneath it were clipped to pay
// for it. Anything global belongs here now; a tab's own settings stay in
// the tab.
DismissablePopup {
    id: root

    property real contentWidth: 320

    // Hangs under the corner button, right edges aligned — AnchoredPopup
    // puts a popup to the right of its trigger, which for a button in the
    // panel's own top-right corner is off the panel.
    property Item anchorItem: null
    property real gap: 6

    property real cachedX: 0
    property real cachedY: 0

    onOpenChanged: {
        if (!open || !anchorItem)
            return;
        const corner = panel.QsWindow.mapFromItem(anchorItem, anchorItem.width, anchorItem.height);
        cachedX = corner.x - panel.implicitWidth;
        cachedY = corner.y + gap;
    }

    contentX: cachedX
    contentY: clampY(cachedY)

    ColumnLayout {
        width: root.contentWidth
        spacing: 10

        // The file chooser is zenity rather than a QML dialog: this is a
        // layer-shell surface, and a Qt dialog from here would be a second
        // toplevel the compositor places wherever it likes. zenity is already
        // installed and comes back on stdout.
        Process {
            id: pickPicture

            command: ["zenity", "--file-selection", "--title=Foto de perfil", "--file-filter=*.png *.jpg *.jpeg *.webp *.gif"]

            stdout: StdioCollector {
                onStreamFinished: {
                    const path = text.trim();
                    if (path.length > 0)
                        Settings.general.profilePicture = path;
                }
            }
        }

        Text {
            text: Strings.tr("prefs.title")
            color: Colors.md3.primary
            font.pixelSize: 13
            font.bold: true
        }

        Field {
            label: Strings.tr("prefs.language")

            Dropdown {
                Layout.fillWidth: true
                options: Strings.languages
                value: Strings.current
                onSelected: newValue => Settings.general.language = newValue
            }
        }

        Field {
            label: Strings.tr("prefs.profile")

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: Settings.general.profilePicture ?? ""
                    color: Colors.md3.on_surface
                    font.pixelSize: 12
                    elide: Text.ElideLeft
                }

                AeroButton {
                    text: Strings.tr("prefs.choose")
                    onClicked: {
                        pickPicture.running = false;
                        pickPicture.running = true;
                    }
                }
            }
        }

        Field {
            label: Strings.tr("prefs.frame")

            // Thumbnails rather than a dropdown of 40 names: these are
            // pieces of art, and "col-lemonlime" tells you nothing. Each
            // cell is the real photo in that real frame, so what you see is
            // what you get.
            Flickable {
                Layout.fillWidth: true
                implicitHeight: 56
                contentWidth: frameRow.width
                flickableDirection: Flickable.HorizontalFlick
                clip: true

                Row {
                    id: frameRow
                    spacing: 6

                    Repeater {
                        model: Skins.profileFrames

                        delegate: Gloss {
                            required property string modelData

                            width: 52
                            height: 52
                            radius: 8
                            color: modelData === Skins.profileFrame ? Colors.md3.surface_container_highest : (frameArea.containsMouse ? Colors.md3.surface_container_high : "transparent")
                            border.width: modelData === Skins.profileFrame ? 1 : 0
                            border.color: Colors.md3.primary

                            FramedPicture {
                                anchors.centerIn: parent
                                size: 44
                                frame: parent.modelData
                                source: Settings.general.profilePicture
                                radius: 4
                            }

                            MouseArea {
                                id: frameArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Settings.general.profileFrame = parent.modelData
                            }
                        }
                    }
                }
            }
        }

        Field {
            label: Strings.tr("prefs.bar")

            Dropdown {
                Layout.fillWidth: true
                options: ["top", "bottom"].map(id => ({
                            value: id,
                            label: Strings.tr("bar." + id)
                        }))
                value: Settings.barAtBottom ? "bottom" : "top"
                onSelected: newValue => Settings.bar.position = newValue
            }
        }

        Field {
            label: Strings.tr("prefs.barClock")

            Dropdown {
                Layout.fillWidth: true
                options: Skins.barClocks.map(id => ({
                            value: id,
                            label: Strings.tr("barClock." + id)
                        }))
                value: Skins.barClock
                onSelected: newValue => Settings.skins.barClock = newValue
            }
        }

        Field {
            visible: Skins.barClock === "dseg7"
            label: Strings.tr("prefs.barClockColor")

            Dropdown {
                Layout.fillWidth: true
                options: ["green", "wallpaper", "contrast"].map(id => ({
                            value: id,
                            label: Strings.tr("barClockColor." + id)
                        }))
                value: Settings.skins.barClockColor
                onSelected: newValue => Settings.skins.barClockColor = newValue
            }
        }

        Field {
            visible: Skins.has("gadgets")
            label: Strings.tr("prefs.tools")

            Dropdown {
                Layout.fillWidth: true
                options: ["gadget", "plain"].map(id => ({
                            value: id,
                            label: Strings.tr("tools." + id)
                        }))
                value: Skins.gadgetTools ? "gadget" : "plain"
                onSelected: newValue => Settings.skins.tools = newValue
            }
        }

        Field {
            label: Strings.tr("prefs.layout")

            Dropdown {
                Layout.fillWidth: true
                options: ["scrolling", "dwindle"].map(id => ({
                            value: id,
                            label: Strings.tr("layout." + id)
                        }))
                value: Settings.general.workspaceLayout ?? "scrolling"
                onSelected: newValue => {
                    // The setting is what layouts.lua reads on every config
                    // re-parse; the dispatch is so it happens now.
                    Settings.general.workspaceLayout = newValue;
                    Quickshell.execDetached(["hyprctl", "dispatch", 'function() hl.config({ general = { layout = "' + newValue + '" } }) end']);
                }
            }
        }

        Field {
            label: Strings.tr("rem.pad")

            Dropdown {
                Layout.fillWidth: true
                options: Skins.reminderPads.map(id => ({
                            value: id,
                            label: Strings.tr("pad." + id)
                        }))
                value: Skins.reminderPad
                onSelected: newValue => Settings.skins.reminderPad = newValue
            }
        }

        Field {
            label: Strings.tr("prefs.sounds")

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                AeroCheck {
                    Layout.fillWidth: true
                    text: Strings.tr("sounds.enabled")
                    checked: Settings.sounds.enabled
                    onToggled: on => Settings.sounds.enabled = on
                }

                Repeater {
                    model: Sounds.events

                    AeroCheck {
                        required property string modelData

                        Layout.fillWidth: true
                        Layout.leftMargin: 18
                        enabled: Settings.sounds.enabled
                        text: Strings.tr("sounds." + modelData)
                        checked: Sounds.isOn(modelData)
                        // Turning one on lets you hear it.
                        onToggled: on => {
                            Sounds.setOn(modelData, on);
                            Sounds.play(modelData);
                        }
                    }
                }

                Slider {
                    Layout.fillWidth: true
                    enabled: Settings.sounds.enabled
                    value: Settings.sounds.volume * 100
                    onMoved: newValue => {
                        Settings.sounds.volume = Math.round(newValue) / 100;
                        sample.restart();
                    }

                    Timer {
                        id: sample
                        interval: 250
                        onTriggered: Sounds.play("notify")
                    }
                }
            }
        }

        Field {
            label: Strings.tr("prefs.terminal").arg(Settings.terminal.transparency)

            Slider {
                Layout.fillWidth: true
                value: Settings.terminal.transparency
                onMoved: newValue => {
                    Settings.terminal.transparency = Math.round(newValue);
                    kitty.restart();
                }

                // kitty.conf includes this file; USR1 makes the open windows
                // read it again.
                Timer {
                    id: kitty
                    interval: 150
                    onTriggered: Quickshell.execDetached(["sh", "-c", 'echo "background_opacity $1" > ~/.config/kitty/opacity.conf; pkill -USR1 -x kitty', "sh", (1 - Settings.terminal.transparency / 100).toFixed(2)])
                }
            }
        }

        AeroButton {
            Layout.fillWidth: true
            iconName: "battery/vertical-charging"
            text: Strings.tr("idle.options")
            onClicked: {
                // The panel holds the keyboard and would sit on top.
                root.dismissRequested();
                InfoPanel.close();
                Windows.power = true;
            }
        }
    }
}
