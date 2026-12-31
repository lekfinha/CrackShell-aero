// Where the Time tab's modules sit once they can go anywhere. Places are
// fractions of the board, [id, x, y, width, height], so they survive the panel
// changing size; the last one in the list is the one on top.

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(Math.max(lo, hi), v));
}

// Inside the board, and no smaller than `min` = [width, height].
function fit(p, min) {
    const w = clamp(p[3], Math.min(1, min[0]), 1), h = clamp(p[4], Math.min(1, min[1]), 1);
    return [p[0], clamp(p[1], 0, 1 - w), clamp(p[2], 0, 1 - h), w, h];
}

// The saved list, minus whatever a hand edit or an older version left wrong.
// Copied by index: JsonAdapter's lists aren't JS Arrays.
function parse(saved, modules) {
    const out = [];
    for (let i = 0; i < (saved?.length ?? 0); i++) {
        const p = [0, 1, 2, 3, 4].map(k => saved[i]?.[k]);
        if (modules.indexOf(p[0]) >= 0 && p.slice(1).every(n => typeof n === "number" && isFinite(n)) && !out.some(o => o[0] === p[0]))
            out.push(p);
    }
    return out;
}

// `places` with `p` in its new spot, on top of the rest.
function put(places, p) {
    return places.filter(o => o[0] !== p[0]).concat([p]);
}

if (typeof module !== "undefined")
    module.exports = { fit, parse, put };
