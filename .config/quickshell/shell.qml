//@ pragma UseQApplication
// Windows 7's icons for whatever apps and devices ask for by name. Only in
// here: the rest of the system keeps the theme it has.
//@ pragma IconTheme CrackShell-Aero

import Quickshell
import qs.services
import qs.modules.bar
import qs.modules.notifications
import qs.modules.infoPanel
import qs.modules.osd
import qs.modules.launcher
import qs.modules.workspaceSelector
import qs.modules.displays
import qs.modules.windows

ShellRoot {
    id: shell

    // One bar per connected screen. A bare `Bar {}` is a single
    // PanelWindow, which the compositor only ever places on ONE output —
    // Variants is what instantiates the delegate once per model entry and
    // tracks hotplug (a screen appearing/disappearing adds/removes its
    // bar). Each instance binds its own `screen` from modelData.
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    // The toasts are always mapped, so they die with the screen they were put
    // on (e.g. the laptop panel going off once the HDMI one is set up). Tied
    // to the first live screen, they are created again on the next one.
    Variants {
        model: Quickshell.screens.slice(0, 1)

        NotificationToasts {
            required property var modelData
            screen: modelData
        }
    }
    NotificationsSidebar {}
    OsdWindow {}
    Launcher {}
    WorkspaceOverlay {}
    DisplaysOverlay {}
    readonly property var _forceInfoPanelInit: InfoPanel
    // Sound has to be equalised from login, not from the first time its
    // popup is opened.
    readonly property var _forceEqualizerInit: Equalizer
    // And what has played is only worth listing if it was being noted down.
    readonly property var _forceQueueInit: Queue
    // For its IPC target.
    readonly property var _forceWindowsInit: Windows
    // Quiet has to come before anybody looks at the bar.
    readonly property var _forceSharingInit: Sharing
    // It has to be listening.
    readonly property var _forceSoundsInit: Sounds
    // Somebody has to be counting while nobody is there.
    readonly property var _forceIdleInit: Idle
    // Its buttons work from login too.
    readonly property var _forceTabletInit: Tablet
    // A block left running has to ring even if its tool is never reopened.
    readonly property var _forcePomodoroInit: Pomodoro
}
