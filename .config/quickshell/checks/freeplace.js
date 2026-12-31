// The free board of the Time tab: modules/infoPanel/tabs/time/freeplace.js.
//
//     node checks/freeplace.js
const assert = require("assert");
const { fit, parse, put } = require("../modules/infoPanel/tabs/time/freeplace.js");

const min = [0.1, 0.2];
assert.deepStrictEqual(fit(["a", 0.9, -1, 0.4, 0.5], min), ["a", 0.6, 0, 0.4, 0.5]);
assert.deepStrictEqual(fit(["a", 0, 0, 0, 9], min), ["a", 0, 0, 0.1, 1]);
assert.deepStrictEqual(fit(["a", 0.5, 0.5, 0.1, 0.1], [3, 3]), ["a", 0, 0, 1, 1]);

const ids = ["a", "b"];
const listLike = { length: 1, 0: { length: 5, 0: "a", 1: 0, 2: 0, 3: 1, 4: 1 } };
assert.deepStrictEqual(parse(listLike, ids), [["a", 0, 0, 1, 1]]);
for (const bad of [undefined, null, "x", 3, [null], [["z", 0, 0, 1, 1]], [["a", 0, 0, 1]], [["a", 0, "0", 1, 1]], [["a", NaN, 0, 1, 1]]])
    assert.deepStrictEqual(parse(bad, ids), []);
assert.strictEqual(parse([["a", 0, 0, 1, 1], ["a", 1, 1, 1, 1]], ids).length, 1);
assert.deepStrictEqual(put([["a", 0], ["b", 0]], ["a", 1]), [["b", 0], ["a", 1]]);
console.log("ok");
