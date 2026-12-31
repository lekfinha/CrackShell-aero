// The equaliser as PipeWire sees it: a filter-chain config to start it with
// and a Props object to move it while it runs. Loaded by QML and by
// checks/equalizer.py alike, so no `.pragma library`.
//
// Ten peaking filters an octave apart — Q 1.41 is the width at which each one
// hands over to the next — after a high shelf at 0 Hz, which is how
// filter-chain spells "plain gain in dB". The bass and treble knobs are a
// shelf each, on top of the bands and without moving them.

var FREQUENCIES = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000];
var BAND_LIMIT = 15;
var PREAMP_LIMIT = 24;
var TONE_LIMIT = 12;
var NODE = "crackshell_eq";

// Flat first; the rest are the usual suspects, in dB per band.
var PRESETS = [
    { id: "flat", bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
    { id: "bass", bands: [6, 5.5, 4.5, 3, 1, 0, 0, 0, 0, 0] },
    { id: "treble", bands: [0, 0, 0, 0, 0, 1, 2.5, 4, 5, 6] },
    { id: "rock", bands: [4.5, 4, 3, 1, -1, -1, 1, 2.5, 3.5, 4] },
    { id: "pop", bands: [-1, 0, 1.5, 3, 3.5, 2.5, 1, 0, -0.5, -1] },
    { id: "jazz", bands: [3, 2.5, 1.5, 2, -1, -1, 0, 1.5, 2.5, 3] },
    { id: "classical", bands: [4, 3, 2.5, 2, -1, -1, 0, 2, 3, 3.5] },
    { id: "electronic", bands: [5, 4.5, 2, 0, -2, 1.5, 1, 1.5, 4, 5] },
    { id: "voice", bands: [-4, -3, -1, 1, 3, 4, 4, 3, 1, -1] }
];

// config.json is edited by hand, and this ends up in a config file: only a
// number in range ever gets through.
function gain(value, limit) {
    var n = Number(value);
    return isFinite(n) ? Math.max(-limit, Math.min(limit, n)) : 0;
}

// `tone` is [bass, treble].
function gains(preamp, bands, tone) {
    var out = [["preamp", gain(preamp, PREAMP_LIMIT)]];
    out.push(["bass", gain(tone ? tone[0] : 0, TONE_LIMIT)]);
    out.push(["treble", gain(tone ? tone[1] : 0, TONE_LIMIT)]);
    for (var i = 0; i < FREQUENCIES.length; i++)
        out.push(["band" + i, gain(bands ? bands[i] : 0, BAND_LIMIT)]);
    return out;
}

// What `pw-cli set-param <NODE> Props` takes.
function props(preamp, bands, tone) {
    return "{ params = [ " + gains(preamp, bands, tone).map(function (g) {
        return '"' + g[0] + ':Gain" ' + g[1].toFixed(2);
    }).join(" ") + " ] }";
}

// `filter.smart` is what keeps this out of the way: WirePlumber slips the
// filter in between whatever plays and whichever output is the default, and
// follows when that changes. The default output stays the real one, so the
// volume keys and the output picker never see this.
function config(preamp, bands, tone) {
    var shelves = { preamp: ["bq_highshelf", 0, "1.0"], bass: ["bq_lowshelf", 100, "0.7"], treble: ["bq_highshelf", 8000, "0.7"] };
    var list = gains(preamp, bands, tone);
    var nodes = list.map(function (g, i) {
        var f = shelves[g[0]] || ["bq_peaking", FREQUENCIES[i - 3], "1.41"];
        return '                    { type = builtin name = ' + g[0] + ' label = ' + f[0]
            + ' control = { "Freq" = ' + f[1].toFixed(1) + ' "Q" = ' + f[2] + ' "Gain" = ' + g[1].toFixed(2) + ' } }';
    });
    var links = list.slice(1).map(function (g, i) {
        return '                    { output = "' + list[i][0] + ':Out" input = "' + g[0] + ':In" }';
    });
    return [
        "# Written by CrackShell's equaliser; changes here are overwritten.",
        "context.properties = { log.level = 0 }",
        "context.spa-libs = {",
        "    audio.convert.* = audioconvert/libspa-audioconvert",
        "    support.* = support/libspa-support",
        "}",
        "context.modules = [",
        "    { name = libpipewire-module-rt args = { } flags = [ ifexists nofail ] }",
        "    { name = libpipewire-module-protocol-native }",
        "    { name = libpipewire-module-client-node }",
        "    { name = libpipewire-module-adapter }",
        "    { name = libpipewire-module-filter-chain",
        "        args = {",
        '            node.description = "CrackShell EQ"',
        '            media.name = "CrackShell EQ"',
        "            filter.graph = {",
        "                nodes = [",
        nodes.join("\n"),
        "                ]",
        "                links = [",
        links.join("\n"),
        "                ]",
        "            }",
        "            audio.channels = 2",
        "            audio.position = [ FL FR ]",
        "            capture.props = {",
        "                node.name = " + NODE,
        "                media.class = Audio/Sink",
        "                filter.smart = true",
        "                filter.smart.name = crackshell-eq",
        "            }",
        "            playback.props = {",
        "                node.name = " + NODE + "_output",
        "                node.passive = true",
        "            }",
        "        }",
        "    }",
        "]",
        ""
    ].join("\n");
}

if (typeof module !== "undefined")
    module.exports = { PRESETS: PRESETS, FREQUENCIES: FREQUENCIES, BAND_LIMIT: BAND_LIMIT, TONE_LIMIT: TONE_LIMIT, NODE: NODE, gains: gains, config: config, props: props };
