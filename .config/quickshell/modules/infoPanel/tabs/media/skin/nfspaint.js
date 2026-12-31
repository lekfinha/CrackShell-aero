// Which of Need for Speed's seven paints goes with a cover, from matugen's
// source colour for it: the one whose dial is closest in hue. The first is
// black with a blue dial, and takes covers with no colour to read.
var HUES = { 2: 205, 3: 95, 4: 290, 5: 328, 6: 8, 7: 45 };

function forColor(hex) {
    const m = /^#?([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(hex || "");
    if (!m)
        return 1;
    const r = parseInt(m[1], 16), g = parseInt(m[2], 16), b = parseInt(m[3], 16);
    const max = Math.max(r, g, b), c = max - Math.min(r, g, b);
    // 4285f4 is what matugen answers when an image has no colour at all.
    if (c < 32 || /4285f4$/i.test(hex))
        return 1;
    const h = 60 * (max === r ? ((g - b) / c + 6) % 6 : max === g ? (b - r) / c + 2 : (r - g) / c + 4);
    const away = paint => Math.min(Math.abs(h - HUES[paint]), 360 - Math.abs(h - HUES[paint]));
    return Number(Object.keys(HUES).reduce((best, paint) => away(paint) < away(best) ? paint : best));
}

if (typeof module !== "undefined")
    module.exports = { forColor };
