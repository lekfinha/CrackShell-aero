pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.widgets
import qs.config
import qs.services
import qs.modules.windows
import "actions"

DismissablePopup {
    id: root

    // DismissablePopup has no `closed` signal of its own — the animation-
    // aware signal is internal (PanelBase.closed, consumed by
    // DismissablePopup's own `onClosed: root.shown = false`). `shown` is
    // what's exposed externally, and it only flips false after that same
    // close animation finishes, so this still avoids flashing the home
    // view mid-fade.
    onShownChanged: if (!shown) {
        nav.reset();
        root.page = 0;
    }

    // Which page of the home grid is showing. The computer tools (capture,
    // clipboard, glyphs…) and the practical ones (calculator, converters,
    // IP) are different enough errands that stacking all twelve tiles in
    // one tall column would be worse than a swipe-sized pager.
    property int page: 0

    // For actions that capture the screen or start recording (color
    // picker, screenshot, record): the popup closing isn't actually the
    // problem — dismissRequested() plays PanelBase's normal fade fine.
    // The issue is hyprpicker/hyprshot/wf-recorder starting almost
    // instantly and grabbing the screen before that fade (or the
    // compositor unmapping the surface) has actually finished, which is
    // timing this QML side can't fully guarantee either way. Delaying the
    // action itself by a real wall-clock amount sidesteps that
    // uncertainty, rather than trying to force this window to hide
    // synchronously.
    function runAfterDismiss(action) {
        dismissRequested();
        dismissDelay.action = action;
        dismissDelay.restart();
    }

    Item {
        Timer {
            id: dismissDelay
            interval: 400
            repeat: false
            property var action: null
            onTriggered: {
                if (action)
                    action();
                action = null;
            }
        }
    }

    readonly property string _ocrScript: Quickshell.shellDir + "/services/scripts/run-ocr.sh"

    // Jumps straight to a sub-view, bypassing the home grid — used by the
    // IPC handler below (a compositor keybind has already picked which
    // utility it wants, so there's no reason to show the grid first and
    // make the user click again). nav.reset() first so this always lands
    // cleanly on the requested view: if the popup was already open on
    // some other view, "back" from here should lead to home, not to
    // whatever was open before.
    //
    // Setting `open` here directly is safe specifically because
    // MiscAppsButton.qml only ever assigns it imperatively
    // (`popup.open = !popup.open`), never binds it live (`open:
    // someCondition`) — see DismissablePopup's own header comment on why
    // writing to `open` from outside would be unsafe if it did.
    function openView(component, title) {
        open = true;
        nav.reset();
        nav.push(component, title);
    }

    // Compositor keybinds call these via:
    //   qs ipc call miscApps clipboard
    //   qs ipc call miscApps emoji
    //   qs ipc call miscApps glyphs
    // (`qs ipc show` lists them). Only meaningful with a single bar
    // instance — if this shell ever runs a MiscAppsButton/MiscAppsPanel
    // per monitor, every instance would try to register the same
    // "miscApps" target and collide. Fine for now per your "just open it
    // like the nav stack GUI would" ask; flag if multi-monitor bars ever
    // become a thing.
    Item {
        IpcHandler {
            target: "miscApps"

            // The grid itself, for a keybind that wants the tools panel
            // without picking a tool first.
            function toggle(): void {
                root.open = !root.open;
            }

            function clipboard(): void {
                root.openView(clipboardView, Strings.tr("tools.clipboard"));
            }

            function emoji(): void {
                root.openView(emojiView, Strings.tr("tools.emojis"));
            }

            function glyphs(): void {
                root.openView(nerdFontView, Strings.tr("tools.glyphs"));
            }

            // The second page's tools, same idea: a keybind has already
            // said which one it wants, so skip the grid.
            function calculator(): void {
                root.openView(calculatorView, Strings.tr("tools.calculator"));
            }

            function units(): void {
                root.openView(unitsView, Strings.tr("tools.units"));
            }

            function currency(): void {
                root.openView(currencyView, Strings.tr("tools.currency"));
            }

            function ip(): void {
                root.openView(ipView, Strings.tr("tools.ip"));
            }

            function pomodoro(): void {
                root.openView(pomodoroView, Strings.tr("tools.pomodoro"));
            }

            function setlist(): void {
                root.openView(setlistView, Strings.tr("tools.setlist"));
            }

            function transcript(): void {
                root.openView(transcriptView, Strings.tr("tools.transcript"));
            }

            function mining(): void {
                root.openView(miningView, Strings.tr("tools.mining"));
            }
        }
    }

    NavStack {
        id: nav

        Column {
            spacing: 4

            // --- page 1: the computer tools ---------------------------------
            Column {
                visible: root.page === 0
                spacing: 4

                Row {
                    spacing: 4

                    UtilityButton {
                        iconName: "media/screenshot"
                        label: Strings.tr("tools.screenshot")
                        onClicked: nav.push(screenshotView, Strings.tr("tools.screenshot"))
                    }

                    UtilityButton {
                        iconName: "media/record"
                        label: Strings.tr("tools.record")
                        onClicked: nav.push(recordView, Strings.tr("tools.record"))
                    }
                }

                Row {
                    spacing: 4

                    UtilityButton {
                        iconName: "media/colorpicker"
                        label: Strings.tr("tools.colorPicker")
                        // No sub-view for this one — just fire the picker and
                        // close, same as clicking outside the popup would.
                        onClicked: root.runAfterDismiss(() => Quickshell.execDetached(["hyprpicker", "-a", "-q"]))
                    }

                    UtilityButton {
                        iconName: "common/clipboard"
                        label: Strings.tr("tools.clipboard")
                        onClicked: nav.push(clipboardView, Strings.tr("tools.clipboard"))
                    }
                }

                Row {
                    spacing: 4

                    UtilityButton {
                        iconName: "common/emoji"
                        label: Strings.tr("tools.emojis")
                        onClicked: nav.push(emojiView, Strings.tr("tools.emojis"))
                    }

                    UtilityButton {
                        iconName: "common/nerdfont"
                        label: Strings.tr("tools.glyphs")
                        onClicked: nav.push(nerdFontView, Strings.tr("tools.glyphs"))
                    }
                }

                Row {
                    spacing: 4

                    UtilityButton {
                        iconName: "media/ocr"
                        label: "OCR"
                        onClicked: root.runAfterDismiss(() => Quickshell.execDetached(["bash", root._ocrScript]))
                    }

                    UtilityButton {
                        iconName: "media/qr-code"
                        label: Strings.tr("tools.qr")
                        onClicked: nav.push(qrCodeView, Strings.tr("tools.qr"))
                    }
                }
            }

            // --- page 2: the practical tools --------------------------------
            Column {
                visible: root.page === 1
                spacing: 4

                Row {
                    spacing: 4

                    UtilityButton {
                        iconName: "common/calculator"
                        label: Strings.tr("tools.calculator")
                        onClicked: nav.push(calculatorView, Strings.tr("tools.calculator"))
                    }

                    UtilityButton {
                        iconName: "common/ruler"
                        label: Strings.tr("tools.units")
                        onClicked: nav.push(unitsView, Strings.tr("tools.units"))
                    }
                }

                Row {
                    spacing: 4

                    UtilityButton {
                        iconName: "common/coins"
                        label: Strings.tr("tools.currency")
                        onClicked: nav.push(currencyView, Strings.tr("tools.currency"))
                    }

                    UtilityButton {
                        iconName: "common/globe"
                        label: Strings.tr("tools.ip")
                        onClicked: nav.push(ipView, Strings.tr("tools.ip"))
                    }
                }

                Row {
                    spacing: 4

                    UtilityButton {
                        iconName: "common/pomodoro"
                        label: Strings.tr("tools.pomodoro")
                        onClicked: nav.push(pomodoroView, Strings.tr("tools.pomodoro"))
                    }

                    UtilityButton {
                        iconName: "common/gestures"
                        label: Strings.tr("tools.tablet")
                        onClicked: root.runAfterDismiss(() => Windows.tablet = true)
                    }
                }

                Row {
                    spacing: 4

                    UtilityButton {
                        iconName: "media/setlist"
                        label: Strings.tr("tools.setlist")
                        onClicked: nav.push(setlistView, Strings.tr("tools.setlist"))
                    }

                    UtilityButton {
                        iconName: "media/transcript"
                        label: Strings.tr("tools.transcript")
                        onClicked: nav.push(transcriptView, Strings.tr("tools.transcript"))
                    }
                }

                UtilityButton {
                    implicitWidth: 156 // alone in its row
                    iconName: "common/coins"
                    gif: Skins.has("media/mining.gif") ? Quickshell.shellDir + "/assets/icons/media/mining.gif" : ""
                    label: Strings.tr("tools.mining")
                    onClicked: nav.push(miningView, Strings.tr("tools.mining"))
                }
            }

            // --- pager ------------------------------------------------------
            Item {
                width: 156 // two tiles plus the gap between them
                height: 20

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Repeater {
                        model: 2

                        Rectangle {
                            required property int index

                            width: 8
                            height: 8
                            radius: 4
                            color: root.page === index ? Colors.md3.primary : Colors.md3.surface_container_highest

                            Behavior on color {
                                ColorAnimation {
                                    duration: 120
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                // Bigger than the dot itself: an 8px target
                                // is a miss waiting to happen.
                                anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.page = parent.index
                            }
                        }
                    }
                }
            }
        }
    }

    // Sub-views — each button above swaps the popup content for one of
    // these via NavStack. The back arrow + title in the header come from
    // NavStack for free.
    Item {
        Component {
            id: screenshotView

            ScreenshotOptions {
                onOptionSelected: command => root.runAfterDismiss(() => Quickshell.execDetached(["sh", "-c", command]))
            }
        }

        Component {
            id: recordView

            RecordOptions {
                // Recording.start() itself is the delayed action here —
                // same reasoning as the screenshot/color-picker commands,
                // just going through the service instead of execDetached.
                onRecordRequested: mode => root.runAfterDismiss(() => Recording.start(mode))
            }
        }

        Component {
            id: clipboardView

            ClipboardBoard {
                ClipboardOptions {
                    // Plain dismiss, no delayed action — copying to the
                    // clipboard has no visible-in-capture race to work around
                    // like the color picker/screenshot/record actions do.
                    onEntrySelected: root.dismissRequested()
                    onEscapePressed: root.dismissRequested()
                }
            }
        }

        Component {
            id: emojiView

            EmojiOptions {
                onEntrySelected: root.dismissRequested()
                onEscapePressed: root.dismissRequested()
            }
        }

        Component {
            id: nerdFontView

            NerdFontOptions {
                onEntrySelected: root.dismissRequested()
                onEscapePressed: root.dismissRequested()
            }
        }

        Component {
            id: calculatorView

            CalculatorOptions {
                onEscapePressed: root.dismissRequested()
            }
        }

        Component {
            id: unitsView

            GadgetShell {
                art: "converter"

                UnitConverterOptions {
                    onEscapePressed: root.dismissRequested()
                }
            }
        }

        Component {
            id: currencyView

            GadgetShell {
                art: "converter"

                CurrencyOptions {
                    onEscapePressed: root.dismissRequested()
                }
            }
        }

        Component {
            id: ipView

            GadgetShell {
                art: "ip"

                IpLocationOptions {}
            }
        }

        Component {
            id: pomodoroView

            PomodoroOptions {
                onEscapePressed: root.dismissRequested()
            }
        }

        Component {
            id: setlistView

            SetlistOptions {
                onDismissed: root.dismissRequested()
            }
        }

        Component {
            id: transcriptView

            TranscriptOptions {
                onDismissed: root.dismissRequested()
            }
        }

        Component {
            id: miningView

            MiningOptions {
                onEscapePressed: root.dismissRequested()
                onPickRequested: root.runAfterDismiss(() => Mining.pick())
                onStartRequested: root.runAfterDismiss(() => Mining.start())
            }
        }

        Connections {
            target: Mining

            function onPicked() {
                root.openView(miningView, Strings.tr("tools.mining"));
            }
        }

        Component {
            id: qrCodeView

            QrCodeOptions {
                onScanRequested: command => root.runAfterDismiss(() => Quickshell.execDetached(["bash", command]))
                onEscapePressed: root.dismissRequested()
            }
        }
    }

    // Local to this popup's home view — not promoted to widgets/ since
    // nothing outside misc apps needs this exact tile style.
    component UtilityButton: Item {
        id: utilityButton

        signal clicked

        property string iconName: ""
        // Instead of the icon.
        property string gif: ""
        property string label: ""

        readonly property bool hovered: mouseArea.containsMouse
        readonly property bool pressed: mouseArea.pressed

        implicitWidth: 76
        implicitHeight: 76

        Gloss {
            anchors.fill: parent
            radius: 16
            color: utilityButton.pressed ? Colors.md3.surface_container_highest : utilityButton.hovered ? Colors.md3.surface_container_high : Colors.md3.surface_container

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 6

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !utilityButton.gif
                name: utilityButton.iconName
                size: 30
            }

            AnimatedImage {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !!utilityButton.gif
                source: utilityButton.gif
                playing: root.shown && visible
                height: 42
                width: 40
                fillMode: Image.PreserveAspectFit
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: utilityButton.label
                color: Colors.md3.on_surface
                font.pixelSize: 12
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: utilityButton.clicked()
        }
    }
}
