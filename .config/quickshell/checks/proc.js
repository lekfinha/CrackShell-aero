// node checks/proc.js
const assert = require("assert");
const { parse } = require("../services/proc.js");
const dump = (user, idle, rx, up, ticks) => [
    `cpu  ${user} 0 0 ${idle} 0 0 0 0 50 0\ncpu0 ${user} 0 0 ${idle} 0 0 0 0 50 0\nintr 1`,
    "MemTotal: 1000 kB\nMemAvailable: 400 kB",
    `Inter-| x\n face |bytes\n    lo: 9 0 0 0 0 0 0 0 9 0\n wlan0: ${rx} 0 0 0 0 0 0 0 10 0`,
    `${up} 1`,
    `42 (we (i) rd) S 1 1 1 0 -1 0 0 0 0 0 ${ticks} 0 0 0 20 0 3 0 777 0 10 0\n2 (kthreadd) S 0 0 0 0 -1 0 0 0 0 0 0 0 0 0 20 0 1 0 5 0 0 0`,
    "   42  1000 ana /usr/bin/weird --flag\n    2     0 root [kthreadd]"
].join("\n@@\n");
const a = parse(dump(100, 100, 1000, 10, 0), null);
assert.deepStrictEqual(a.cpus, [0, 0]);
const b = parse(dump(125, 175, 3000, 12, 20), a);
assert.deepStrictEqual(b.cpus, [25, 25]);
assert.deepStrictEqual(b.net, [{ name: "wlan0", down: 1000, up: 0, total: 3010 }]);
assert.strictEqual(b.mem.MemTotal, 1024000);
const p = b.procs[0];
assert.strictEqual(p.name, "we (i) rd");
assert.strictEqual(p.cpu, 20);
assert.strictEqual(p.memory, 40960);
assert.deepStrictEqual([p.uid, p.user, p.args, p.kernel], [1000, "ana", "/usr/bin/weird --flag", false]);
assert.strictEqual(b.procs[1].kernel, true);
assert.strictEqual(b.threads, 4);
assert.strictEqual(parse("", null), null);
console.log("ok");
