// The arithmetic behind the tablet window. A mapping is two rectangles in
// fractions of what they sit on — `area` of the tablet, `region` of the
// screen — so it means the same on another tablet or another monitor.

function full() {
    return { x: 0, y: 0, w: 1, h: 1 };
}

function _centred(w, h) {
    return { x: (1 - w) / 2, y: (1 - h) / 2, w: w, h: h };
}

// The biggest area of the tablet with the shape of the region, so a circle
// drawn is a circle seen. `scale` shrinks it.
function matching(tablet, screen, region, scale) {
    const want = (screen.width * region.w) / (screen.height * region.h);
    const have = tablet.width / tablet.height;
    const w = want > have ? 1 : want / have;
    return _centred(w * scale, (want > have ? have / want : 1) * scale);
}

// `ratio` is w/h in the same fractions, or 0 to let go of it. `mode` is
// "move" or the corner that is being pulled: "tl", "tr", "bl", "br".
function drag(rect, mode, dx, dy, ratio) {
    const least = 0.04;
    if (mode === "move")
        return {
            x: Math.max(0, Math.min(1 - rect.w, rect.x + dx)),
            y: Math.max(0, Math.min(1 - rect.h, rect.y + dy)),
            w: rect.w, h: rect.h
        };
    const left = mode[1] === "l", top = mode[0] === "t";
    // How far it can grow with the opposite corner nailed down.
    const roomW = left ? rect.x + rect.w : 1 - rect.x;
    const roomH = top ? rect.y + rect.h : 1 - rect.y;
    let w = Math.max(least, Math.min(roomW, rect.w + (left ? -dx : dx)));
    let h = Math.max(least, Math.min(roomH, rect.h + (top ? -dy : dy)));
    if (ratio > 0) {
        w = Math.min(Math.max(w, h * ratio), roomW, roomH * ratio);
        h = w / ratio;
    }
    return {
        x: left ? rect.x + rect.w - w : rect.x,
        y: top ? rect.y + rect.h - h : rect.y,
        w: w, h: h
    };
}

function mm(area, tablet) {
    const r = v => Math.round(v * 100) / 100;
    return { x: r(area.x * tablet.width), y: r(area.y * tablet.height), w: r(area.w * tablet.width), h: r(area.h * tablet.height) };
}

// What Hyprland reads, both live and from the generated file. The area is
// always spelled out, even when it is the whole tablet: once set, Hyprland
// doesn't go back to "all of it" by being given a zero.
function lua(map, tablet, screen) {
    const vec = (x, y) => "{ " + x + ", " + y + " }";
    const a = mm(map.area, tablet);
    const px = v => Math.round(v);
    const fields = [
        'output = "' + map.output.replace(/[^\w.:-]/g, "") + '"',
        "region_position = " + vec(px(map.region.x * screen.width), px(map.region.y * screen.height)),
        "region_size = " + vec(px(map.region.w * screen.width), px(map.region.h * screen.height)),
        "active_area_position = " + vec(a.x, a.y),
        "active_area_size = " + vec(a.w, a.h),
        "left_handed = " + !!map.leftHanded,
        "relative_input = " + !!map.relative
    ];
    return "hl.config({ input = { tablet = { " + fields.join(", ") + " } } })";
}

if (typeof module !== "undefined")
    module.exports = { full, matching, drag, mm, lua };
