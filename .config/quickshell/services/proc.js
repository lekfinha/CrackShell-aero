// Turns one dump of /proc into what the task manager shows. The rates are
// differences, so each call takes what the previous one returned.
//
// Sections, split by "@@" lines: /proc/stat, /proc/meminfo, /proc/net/dev,
// /proc/uptime, every /proc/<pid>/stat, and `ps -eo pid=,uid=,user:32=,args=`.
function parse(text, prev) {
    const parts = text.split("\n@@\n");
    if (parts.length < 6)
        return null;
    const [stat, meminfo, netdev, uptime, stats] = parts;
    const args = parts.slice(5).join("\n@@\n");
    const out = { cpus: [], net: [], procs: [], raw: { cpus: [], net: {}, procs: {} }, threads: 0 };

    for (const line of stat.split("\n")) {
        if (!line.startsWith("cpu"))
            continue;
        // guest time is already inside user time, so stop at steal.
        const n = line.trim().split(/\s+/).slice(1, 9).map(Number);
        const now = { total: n.reduce((a, b) => a + b, 0), idle: n[3] + n[4] };
        const was = prev?.raw.cpus[out.raw.cpus.length];
        const total = was ? now.total - was.total : 0;
        out.raw.cpus.push(now);
        out.cpus.push(total > 0 ? Math.max(0, Math.min(100, 100 * (1 - (now.idle - was.idle) / total))) : 0);
    }
    const elapsed = prev ? out.raw.cpus[0].total - prev.raw.cpus[0].total : 0;

    out.mem = {};
    for (const line of meminfo.split("\n")) {
        const m = line.match(/^(\w+):\s+(\d+)/);
        if (m)
            out.mem[m[1]] = m[2] * 1024;
    }

    out.uptime = parseFloat(uptime);
    const seconds = prev ? out.uptime - prev.uptime : 0;
    for (const line of netdev.split("\n")) {
        const m = line.match(/^\s*(\S+):\s*(.*)$/);
        if (!m || m[1] === "lo")
            continue;
        const f = m[2].trim().split(/\s+/).map(Number);
        const was = prev?.raw.net[m[1]];
        out.raw.net[m[1]] = [f[0], f[8]];
        const rate = i => was && seconds > 0 ? Math.max(0, (out.raw.net[m[1]][i] - was[i]) / seconds) : 0;
        out.net.push({ name: m[1], down: rate(0), up: rate(1), total: f[0] + f[8] });
    }

    const who = {};
    for (const line of args.split("\n")) {
        const m = line.match(/^\s*(\d+)\s+(\d+)\s+(\S+)\s+(.*)$/);
        if (m)
            who[m[1]] = { uid: +m[2], user: m[3], args: m[4] };
    }

    for (const line of stats.split("\n")) {
        // The name sits in parentheses and may hold spaces and more of them.
        const open = line.indexOf("("), close = line.lastIndexOf(")");
        if (open < 0)
            continue;
        const pid = parseInt(line);
        const f = line.slice(close + 2).split(" "); // f[0] is field 3, the state
        const ticks = +f[11] + +f[12];
        // Start time too, so a recycled pid isn't taken for its predecessor.
        const key = pid + ":" + f[19];
        const was = prev?.raw.procs[key];
        out.raw.procs[key] = ticks;
        out.threads += +f[17];
        out.procs.push({
            pid, key,
            name: line.slice(open + 1, close),
            kernel: pid === 2 || +f[1] === 2,
            cpu: was !== undefined && elapsed > 0 ? Math.max(0, 100 * (ticks - was) / elapsed) : 0,
            memory: f[21] * 4096,
            uid: who[pid]?.uid ?? -1,
            user: who[pid]?.user ?? "",
            args: who[pid]?.args ?? ""
        });
    }
    return out;
}

if (typeof module !== "undefined")
    module.exports = { parse };
