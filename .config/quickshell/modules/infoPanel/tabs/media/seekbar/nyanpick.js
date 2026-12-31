// Which nyan pack goes with a cover, from matugen's source colour for it.
// The ranges follow each pack's own art: the Apple cat is red, Aurora's
// rainbow runs green to cyan, Disco's cat is blue, Lovely is all pink. The
// classic takes the yellows its pop-tart is, and covers with no colour to
// read.
function forColor(hex) {
    const m = /^#?([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(hex || "");
    if (!m)
        return "nyan";
    const r = parseInt(m[1], 16), g = parseInt(m[2], 16), b = parseInt(m[3], 16);
    const max = Math.max(r, g, b), c = max - Math.min(r, g, b);
    // 4285f4 is what matugen answers when an image has no colour at all.
    if (c < 32 || /4285f4$/i.test(hex))
        return "nyan-bw";
    const h = 60 * (max === r ? ((g - b) / c + 6) % 6 : max === g ? (b - r) / c + 2 : (r - g) / c + 4);
    if (h < 40 || h >= 345)
        return "nyan-apple";
    if (h < 70)
        return "nyan";
    if (h < 200)
        return "nyan-aurora";
    if (h < 265)
        return "nyan-disco";
    return "nyan-lovely";
}

if (typeof module !== "undefined")
    module.exports = { forColor };
