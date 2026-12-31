// Which Nyan goes with which cover: node checks/nyanpick.js
const { forColor } = require("../modules/infoPanel/tabs/media/seekbar/nyanpick.js");
const cases = { "#c01818": "nyan-apple", "#d06a20": "nyan-apple", "#e8d020": "nyan", "#209040": "nyan-aurora", "#10b0b8": "nyan-aurora", "#2040c0": "nyan-disco", "#8020c0": "nyan-lovely", "#e040a0": "nyan-lovely", "#808080": "nyan-bw", "#4285f4": "nyan-bw", "": "nyan" };
let bad = 0;
for (const hex in cases) {
    const got = forColor(hex);
    if (got !== cases[hex]) { bad++; console.log(`FAIL ${hex}: ${got}, want ${cases[hex]}`); }
}
console.log(bad ? `${bad} bad` : "ok");
process.exit(bad ? 1 : 0);
