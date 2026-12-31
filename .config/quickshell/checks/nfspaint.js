// node checks/nfspaint.js
const assert = require("assert");
const { forColor } = require("../modules/infoPanel/tabs/media/skin/nfspaint.js");

for (const [hex, paint] of [["#1e6fd0", 2], ["#4cc22a", 3], ["#9030b8", 4], ["#e8308c", 5], ["#d02010", 6], ["#f00020", 6], ["#f0b810", 7],
    ["#808488", 1], ["#4285f4", 1], ["", 1], [undefined, 1]])
    assert.strictEqual(forColor(hex), paint, String(hex));
console.log("ok");
