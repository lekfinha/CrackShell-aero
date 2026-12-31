pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "equalizer.js" as Eq

// The computer-wide equaliser: a preamp and ten bands over whatever is
// playing, whichever app it comes from. PipeWire does the filtering — see
// equalizer.js for what it's told and equalizer.sh for how it's kept alive.
//
// The gains live here while they're being moved and reach config.json once
// they settle; every step of a drag would otherwise rewrite that file.
Singleton {
    id: root

    readonly property var frequencies: Eq.FREQUENCIES
    readonly property int bandLimit: Eq.BAND_LIMIT
    readonly property int preampLimit: Eq.PREAMP_LIMIT
    readonly property int toneLimit: Eq.TONE_LIMIT

    readonly property bool enabled: Settings.equalizer.enabled
    property real preamp: 0
    property var bands: []
    // The two knobs: a shelf each, over whatever the bands are doing.
    property real bass: 0
    property real treble: 0
    property bool failed: false
    property bool _saving: false

    // How far the loudest band pushes past full scale. Above 0, loud music
    // has nowhere to go and clips.
    readonly property real overshoot: Math.max(0, ...root.bands.map((g, i) => g + (i < 3 ? root.bass : i > 7 ? root.treble : 0))) + root.preamp

    function setPreamp(gain) {
        root.preamp = Math.round(gain * 10) / 10;
        root._moved();
    }

    function setBand(index, gain) {
        const next = root.bands.slice();
        next[index] = Math.round(gain * 10) / 10;
        root.bands = next;
        root._moved();
    }

    function setTone(which, gain) {
        root[which] = Math.round(gain * 10) / 10;
        root._moved();
    }

    // The one these gains are, or "custom".
    readonly property string preset: Eq.PRESETS.find(p => p.bands.join() === root.bands.join())?.id ?? "custom"

    // From "custom" either way starts over at an end of the list.
    function stepPreset(step) {
        const count = Eq.PRESETS.length;
        const from = Eq.PRESETS.findIndex(p => p.id === root.preset);
        root.bands = Eq.PRESETS[from < 0 ? (step > 0 ? 0 : count - 1) : (from + step + count) % count].bands.slice();
        root._moved();
    }

    function reset() {
        root.preamp = root.bass = root.treble = 0;
        root.bands = Eq.FREQUENCIES.map(() => 0);
        root._moved();
    }

    function _moved() {
        save.restart();
        if (root.enabled)
            root._apply();
    }

    function _load() {
        if (save.running || root._saving)
            return;
        const list = Eq.gains(Settings.equalizer.preamp, Settings.equalizer.bands, [Settings.equalizer.bass, Settings.equalizer.treble]).map(g => g[1]);
        if (list.join() === [root.preamp, root.bass, root.treble, ...root.bands].join())
            return;
        root.preamp = list[0];
        root.bass = list[1];
        root.treble = list[2];
        root.bands = list.slice(3);
        if (root.enabled)
            root._apply();
    }

    // One at a time; whatever changed meanwhile goes in the next one.
    property bool _again: false
    function _apply() {
        if (runner.running) {
            root._again = true;
            return;
        }
        root._again = false;
        const script = Quickshell.shellDir + "/services/equalizer.sh";
        const tone = [root.bass, root.treble];
        runner.command = root.enabled ? [script, "on", Eq.config(root.preamp, root.bands, tone), Eq.props(root.preamp, root.bands, tone)] : [script, "off"];
        runner.running = true;
    }

    // Not straight away, and nothing at startup unless it's on: until
    // config.json has been read this says "off", and believing it would cut
    // the sound of an equaliser that has been running since before the shell
    // restarted.
    onEnabledChanged: toggle.restart()
    Component.onCompleted: {
        root._load();
        if (root.enabled)
            toggle.restart();
    }

    Timer {
        id: toggle
        interval: 150
        onTriggered: root._apply()
    }

    Connections {
        target: Settings.equalizer
        function onPreampChanged() {
            root._load();
        }
        function onBandsChanged() {
            root._load();
        }
        function onBassChanged() {
            root._load();
        }
        function onTrebleChanged() {
            root._load();
        }
    }

    Timer {
        id: save
        interval: 500
        onTriggered: {
            // Each of these comes back as a change while the next ones are
            // still the old values.
            root._saving = true;
            Settings.equalizer.preamp = root.preamp;
            Settings.equalizer.bands = root.bands;
            Settings.equalizer.bass = root.bass;
            Settings.equalizer.treble = root.treble;
            root._saving = false;
        }
    }

    Process {
        id: runner
        onExited: code => {
            root.failed = code !== 0;
            if (root._again)
                root._apply();
        }
    }
}
