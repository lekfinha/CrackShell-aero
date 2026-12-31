// node checks/tablet.js
const assert = require("assert");
const T = require("../services/tablet.js");
const tablet = { width: 152, height: 95 }, screen = { width: 1920, height: 1080 };
const near = (a, b) => assert(Math.abs(a - b) < 1e-9, a + " != " + b);
// Same shape as the screen, whichever side is the short one.
for (const s of [screen, { width: 1000, height: 1000 }]) {
    const a = T.matching(tablet, s, T.full(), 1), m = { w: a.w * 152, h: a.h * 95 };
    near(m.w / m.h, s.width / s.height);
    near(Math.max(a.w, a.h), 1);
    near(a.x * 2 + a.w, 1);
}
// Dragging never leaves the board nor turns inside out.
const r = { x: 0.2, y: 0.2, w: 0.5, h: 0.5 };
assert.deepStrictEqual(T.drag(r, "move", 9, -9, 0), { x: 0.5, y: 0, w: 0.5, h: 0.5 });
for (const mode of ["tl", "tr", "bl", "br"])
    for (const [dx, dy] of [[9, 9], [-9, -9], [0.1, -0.05]])
        for (const ratio of [0, 0.5, 2]) {
            const d = T.drag(r, mode, dx, dy, ratio);
            assert(d.x >= -1e-9 && d.y >= -1e-9 && d.x + d.w <= 1 + 1e-9 && d.y + d.h <= 1 + 1e-9 && d.w > 0 && d.h > 0, mode);
            if (ratio) near(d.w / d.h, ratio);
            if (mode[1] === "r") near(d.x, r.x); else near(d.x + d.w, r.x + r.w);
            if (mode[0] === "b") near(d.y, r.y); else near(d.y + d.h, r.y + r.h);
        }
assert.strictEqual(T.lua({ output: 'eDP-1"', area: { x: 0.25, y: 0, w: 0.5, h: 1 }, region: { x: 0.5, y: 0, w: 0.5, h: 1 } }, tablet, screen),
    'hl.config({ input = { tablet = { output = "eDP-1", region_position = { 960, 0 }, region_size = { 960, 1080 }, active_area_position = { 38, 0 }, active_area_size = { 76, 95 }, left_handed = false, relative_input = false } } })');
console.log("ok");
