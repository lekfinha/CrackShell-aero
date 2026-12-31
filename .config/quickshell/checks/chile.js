// The Chilean calendar's contents: modules/infoPanel/tabs/time/chile.js.
// Holidays as published for 2025-2027, moons as printed on a 2026 calendar.
//
//     TZ=America/Santiago node checks/chile.js
const assert = require("assert");
const c = require("../modules/infoPanel/tabs/time/chile.js");

const official = {
    2025: "1-1 4-18 4-19 5-1 5-21 6-20 6-29 7-16 8-15 9-18 9-19 10-12 10-31 11-1 12-8 12-25",
    2026: "1-1 4-3 4-4 5-1 5-21 6-21 6-29 7-16 8-15 9-18 9-19 10-12 10-31 11-1 12-8 12-25",
    2027: "1-1 3-26 3-27 5-1 5-21 6-21 6-28 7-16 8-15 9-17 9-18 9-19 10-11 10-31 11-1 12-8 12-25"
};
for (const y in official) {
    const mine = Object.keys(c.holidays(+y)).map(k => k.split("-").map(Number)).sort((a, b) => a[0] - b[0] || a[1] - b[1]);
    assert.strictEqual(mine.map(([m, d]) => m + 1 + "-" + d).join(" "), official[y]);
}

c.SAINTS.forEach((m, i) => assert.strictEqual(m.length, new Date(2024, i + 1, 0).getDate()));
assert.strictEqual(c.saint(11, 24), "Sta. Adela");

if (process.env.TZ === "America/Santiago")
    assert.deepStrictEqual(c.moons(2026, 11).map(m => [m.phase, ...m.days]), [[3, 1, 30], [0, 8], [1, 17], [2, 23]]);
for (let i = 0; i < 240; i++) {
    const y = 2020 + Math.floor(i / 12), month = i % 12, n = c.moons(y, month).reduce((t, m) => t + m.days.length, 0);
    assert(n >= 3 && n <= 5, y + "-" + month + ": " + n);
    assert.strictEqual(c.weeks(y, month).flat().filter(Boolean).length, new Date(y, month + 1, 0).getDate());
}
console.log("ok");
