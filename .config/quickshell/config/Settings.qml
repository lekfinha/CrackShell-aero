pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    // Which edge the bar is on, and how much of each edge it covers — what a
    // surface that ignores exclusive zones has to keep clear of. Everything
    // that used to assume "top" reads these.
    readonly property bool barAtBottom: bar.position === "bottom"
    readonly property int barExtent: bar.height + bar.margin
    readonly property int barTopInset: barAtBottom ? 0 : barExtent
    readonly property int barBottomInset: barAtBottom ? barExtent : 0

    readonly property JsonObject bar: ConfigLoader.adapter.bar
    readonly property JsonObject shortcutsWindow: ConfigLoader.adapter.shortcutsWindow
    readonly property JsonObject workspaceOverlay: ConfigLoader.adapter.workspaceOverlay
    readonly property JsonObject weather: ConfigLoader.adapter.weather
    readonly property JsonObject wallpaper: ConfigLoader.adapter.wallpaper
    readonly property JsonObject general: ConfigLoader.adapter.general
    readonly property JsonObject network: ConfigLoader.adapter.network
    readonly property JsonObject displays: ConfigLoader.adapter.displays
    readonly property JsonObject media: ConfigLoader.adapter.media
    readonly property JsonObject equalizer: ConfigLoader.adapter.equalizer
    readonly property JsonObject panel: ConfigLoader.adapter.panel
    readonly property JsonObject timeTab: ConfigLoader.adapter.timeTab
    readonly property JsonObject skins: ConfigLoader.adapter.skins
    readonly property JsonObject countdown: ConfigLoader.adapter.countdown
    readonly property JsonObject pomodoro: ConfigLoader.adapter.pomodoro
    readonly property JsonObject tablet: ConfigLoader.adapter.tablet
    readonly property JsonObject terminal: ConfigLoader.adapter.terminal
    readonly property JsonObject transcripts: ConfigLoader.adapter.transcripts
    readonly property JsonObject mining: ConfigLoader.adapter.mining
    readonly property JsonObject sounds: ConfigLoader.adapter.sounds
    readonly property JsonObject idle: ConfigLoader.adapter.idle
    readonly property JsonObject superProductivity: ConfigLoader.adapter.superProductivity
}
