// node checks/diskstats.js
const assert = require("assert"), { parse, between } = require("../services/diskstats.js");
const text = (read, written, busy) => ` 259 0 nvme0n1 10 0 ${read} 5 20 0 ${written} 6 0 ${busy} 11 0 0 0 0 1 1
 259 1 nvme0n1p1 9 0 999999 5 20 0 999999 6 0 99999 11 0 0 0 0 1 1
 253 0 zram0 1 0 8 0 1 0 8 0 0 5 0 0 0 0 0 0 0\n`;
const a = parse(text(1000, 2000, 100)), b = parse(text(3000, 2000, 600));
assert.deepStrictEqual(Object.keys(a), ["nvme0n1"]);
assert.deepStrictEqual(between(a, b, 1000), { read: 2000 * 512, written: 0, busy: 50 });
assert.strictEqual(between(a, b, 100).busy, 100); // never over
assert.deepStrictEqual(between({}, b, 1000), { read: 0, written: 0, busy: 0 });
assert.strictEqual(between(b, a, 1000).read, 0); // another disk with that name
assert.deepStrictEqual(parse(""), {});
console.log("ok");
