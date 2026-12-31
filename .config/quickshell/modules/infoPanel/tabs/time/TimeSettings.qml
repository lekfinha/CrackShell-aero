import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import qs.config
import qs.widgets

// TimeSettings
// ------------
// The Time tab's settings sheet: which modules are shown, which skin each
// one wears, and what the countdown is counting to.
//
// Everything here was already reachable — modules by hand-editing
// `timeTab.hiddenModules`, skins by clicking a widget until it came back
// around, the countdown only by editing config.json. Cycling with nine date
// cards means nine clicks to undo one, which is what made this worth
// building.
//
// Nothing is stored here. Every control writes straight to Settings, whose
// FileView persists it, and reads back from Skins — so the sheet can't drift
// out of step with what's on screen.
Popup {
    id: root

    readonly property var modules: ["calendar", "analog", "digital", "datecard", "countdown"].concat(root.extras)
    readonly property var extras: ["note", "note2", "note3", "photo"]
    readonly property var moduleLabels: ({
            calendar: Strings.tr("time.module.calendar"),
            analog: Strings.tr("time.module.analog"),
            digital: Strings.tr("time.module.digital"),
            datecard: Strings.tr("time.module.datecard"),
            countdown: Strings.tr("time.module.countdown"),
            note: Strings.tr("time.module.note"),
            note2: Strings.tr("time.module.note") + " 2",
            note3: Strings.tr("time.module.note") + " 3",
            photo: Strings.tr("time.module.photo")
        })

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 16

    background: Gloss {
        radius: 12
        color: Colors.md3.surface_container_high
        border.color: Colors.md3.outline_variant
    }

    // Copied by index rather than used directly: JsonAdapter hands back
    // list-likes that aren't JS Arrays, so Array methods on them don't
    // behave — the same trap that made the board drop its saved layout.
    function copied(saved) {
        const out = [];
        if (saved && typeof saved.length === "number")
            for (let i = 0; i < saved.length; i++)
                out.push(saved[i]);
        return out;
    }

    function isShown(id) {
        if (root.extras.indexOf(id) >= 0)
            return root.copied(Settings.timeTab.extras).indexOf(id) >= 0;
        return root.copied(Settings.timeTab.hiddenModules).indexOf(id) < 0;
    }

    // The last visible module can't be hidden — an empty tab has no way back,
    // since the button that reopens this sheet lives on the tab itself.
    readonly property int shownCount: root.modules.filter(id => root.isShown(id)).length

    function setShown(id, on) {
        // Extras are listed when on, the rest when off.
        const extra = root.extras.indexOf(id) >= 0, key = extra ? "extras" : "hiddenModules";
        const list = root.copied(Settings.timeTab[key]).filter(m => m !== id);
        if (on === extra)
            list.push(id);
        Settings.timeTab[key] = list;
    }

    // Skin ids are directory names ("aero-sky"); this is just enough to make
    // them read as words in the list without keeping a second table of
    // display names in step with the first.
    function prettify(id) {
        const words = id.split("-").join(" ");
        return words.charAt(0).toUpperCase() + words.slice(1);
    }

    component SectionTitle: Text {
        Layout.fillWidth: true
        Layout.topMargin: 4
        color: Colors.md3.primary
        font.pixelSize: 13
        font.bold: true
    }

    component SkinRow: ColumnLayout {
        id: skinRow

        required property string label
        // The key into Skins: "analogClock", "dateCard", and so on.
        required property string key
        required property var options

        visible: options.length > 1
        Layout.fillWidth: true
        spacing: 4

        Text {
            text: skinRow.label
            color: Colors.md3.on_surface_variant
            font.pixelSize: 12
        }

        Dropdown {
            Layout.fillWidth: true
            options: skinRow.options.map(id => ({
                        value: id,
                        label: root.prettify(id)
                    }))
            value: Skins[skinRow.key]
            onSelected: newValue => Settings.skins[skinRow.key] = newValue
        }
    }

    component Field: TextField {
        id: field

        Layout.fillWidth: true
        color: Colors.md3.on_surface
        font.pixelSize: 13
        background: Rectangle {
            radius: 6
            color: Colors.md3.surface_container
            border.color: field.activeFocus ? Colors.md3.primary : Colors.md3.outline_variant
        }
    }

    contentItem: Flickable {
        // The skin dropdowns expand inline rather than over the sheet, and
        // the date cards alone add nine rows — enough to outgrow the panel.
        contentHeight: column.implicitHeight
        clip: true

        // A Flickable has no implicit size of its own, so without these the
        // Popup sizes itself to nothing and renders as an empty bar. The
        // caller clamps the height against the panel it sits in.
        implicitWidth: column.implicitWidth
        implicitHeight: column.implicitHeight

        ColumnLayout {
            id: column
            width: parent.width
            spacing: 10

            SectionTitle {
                text: Strings.tr("time.settings.modules")
            }

            Repeater {
                model: root.modules

                AeroCheck {
                    required property string modelData

                    Layout.fillWidth: true
                    text: root.moduleLabels[modelData]
                    checked: root.isShown(modelData)
                    // Unchecking this one would leave nothing behind.
                    enabled: !checked || root.shownCount > 1
                    onToggled: root.setShown(modelData, !checked)
                }
            }

            SectionTitle {
                text: Strings.tr("time.settings.board")
            }

            AeroCheck {
                Layout.fillWidth: true
                text: Strings.tr("time.settings.free")
                checked: Settings.timeTab.free
                onToggled: Settings.timeTab.free = !checked
            }

            Text {
                Layout.fillWidth: true
                text: Strings.tr("time.settings.freeHint")
                color: Colors.md3.on_surface_variant
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }

            SectionTitle {
                text: Strings.tr("time.settings.skins")
            }

            SkinRow {
                label: Strings.tr("time.skin.analog")
                key: "analogClock"
                options: Skins.analogClocks
            }

            SkinRow {
                label: Strings.tr("time.skin.digital")
                key: "digitalClock"
                options: Skins.digitalClocks
            }

            SkinRow {
                label: Strings.tr("time.skin.datecard")
                key: "dateCard"
                options: Skins.dateCards
            }

            SkinRow {
                label: Strings.tr("time.skin.calendar")
                key: "calendarPanel"
                options: Skins.calendarPanels
            }

            SkinRow {
                label: Strings.tr("time.skin.countdown")
                key: "countdownSheet"
                options: Skins.countdownSheets
            }

            SectionTitle {
                text: Strings.tr("time.settings.countdown")
            }

            Text {
                text: Strings.tr("time.settings.event")
                color: Colors.md3.on_surface_variant
                font.pixelSize: 12
            }

            Field {
                text: Settings.countdown.label
                onEditingFinished: Settings.countdown.label = text
            }

            Text {
                text: Strings.tr("time.settings.date")
                color: Colors.md3.on_surface_variant
                font.pixelSize: 12
            }

            Field {
                id: targetField

                text: Settings.countdown.target
                inputMask: "9999-99-99"

                // Only a real date is written back. The mask stops most
                // nonsense, but not 2026-13-45 — and a bad string there
                // makes the countdown read zero with no hint why.
                readonly property bool valid: {
                    const parts = targetField.text.split("-").map(Number);
                    if (parts.length !== 3 || parts.some(isNaN))
                        return false;
                    const d = new Date(parts[0], parts[1] - 1, parts[2]);
                    return d.getFullYear() === parts[0] && d.getMonth() === parts[1] - 1 && d.getDate() === parts[2];
                }

                color: targetField.valid ? Colors.md3.on_surface : Colors.md3.error
                onEditingFinished: if (targetField.valid)
                    Settings.countdown.target = targetField.text
            }
        }
    }
}
