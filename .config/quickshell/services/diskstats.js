// What the disks did between two readings of /proc/diskstats.
// Checked by checks/diskstats.js.

// { name: { read, written, busy } }, bytes and milliseconds since boot. Whole
// disks only: a partition, an encrypted volume or zram would count twice.
function parse(text) {
    const disks = {};
    for (const line of text.split("\n")) {
        const f = line.trim().split(/\s+/);
        if (/^(sd[a-z]+|vd[a-z]+|nvme\d+n\d+|mmcblk\d+)$/.test(f[2] || ""))
            disks[f[2]] = { read: f[5] * 512, written: f[9] * 512, busy: +f[12] };
    }
    return disks;
}

// Bytes a second over all of them, and how much of the time the busiest one
// was at it, 0-100.
function between(before, now, ms) {
    const sum = { read: 0, written: 0, busy: 0 };
    for (const name in now) {
        const was = before[name];
        // One just plugged in, or whose name went to another.
        if (!was || now[name].busy < was.busy || ms <= 0)
            continue;
        sum.read += (now[name].read - was.read) * 1000 / ms;
        sum.written += (now[name].written - was.written) * 1000 / ms;
        sum.busy = Math.max(sum.busy, Math.min(100, (now[name].busy - was.busy) * 100 / ms));
    }
    return sum;
}

if (typeof module !== "undefined")
    module.exports = { parse, between };
