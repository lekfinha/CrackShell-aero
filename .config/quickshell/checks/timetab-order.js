// The board maths behind the Time tab — column sanitising, widths, and where
// a dragged module lands. Mirrored from modules/infoPanel/tabs/TimeTab.qml.
// The gesture has to be felt, but the arithmetic under it is what silently
// drops, duplicates, strands or stacks a module.
//
//     node checks/timetab-order.js

const modules = ["calendar", "analog", "digital", "datecard", "countdown"];
const weights = { calendar: 1.35, analog: 0.62, digital: 0.62, datecard: 0.52, countdown: 0.52 };
const spacing = 8;
const W = 1000;
const H = 400;
const seamFraction = 0.25;

// JsonAdapter hands back list-likes that are NOT JS Arrays, so Array.isArray
// says no to every saved column and the whole board gets thrown away. This is
// the shape the QML has to tolerate, and the regression test below feeds it
// exactly that.
function asList(value) {
  if (value === null || value === undefined || typeof value === "string" || typeof value.length !== "number") return null;
  const out = [];
  for (let i = 0; i < value.length; i++) out.push(value[i]);
  return out;
}

function sanitized(saved) {
  const seen = [], cols = [];
  for (const raw of asList(saved) ?? []) {
    const col = asList(raw);
    if (col === null) continue;
    const kept = col.filter(id => modules.indexOf(id) >= 0 && seen.indexOf(id) < 0);
    for (const id of kept) seen.push(id);
    if (kept.length > 0) cols.push(kept);
  }
  for (const id of modules) if (seen.indexOf(id) < 0) cols.push([id]);
  return cols;
}

const columnWeight = col => col.reduce((w, id) => Math.max(w, weights[id]), 0);

function columnWidths(cols) {
  const total = cols.reduce((t, c) => t + columnWeight(c), 0);
  const usable = W - spacing * Math.max(0, cols.length - 1);
  return cols.map(c => (total > 0 ? (usable * columnWeight(c)) / total : 0));
}

const withoutDragged = (cols, dragged) =>
  cols.map(c => c.filter(id => id !== dragged)).filter(c => c.length > 0);

function dropTarget(cols, dragged, cx, cy) {
  const rest = withoutDragged(cols, dragged);
  const widths = columnWidths(rest);
  let x = 0;
  for (let c = 0; c < rest.length; c++) {
    const w = widths[c], band = w * seamFraction;
    if (cx < x + band) return { col: c, insert: true };
    if (cx < x + w - band) {
      const rows = rest[c].length + 1;
      return { col: c, row: Math.max(0, Math.min(rest[c].length, Math.floor(cy / (H / rows)))), insert: false };
    }
    x += w + spacing;
  }
  return { col: rest.length, insert: true };
}

function applyDrop(cols, dragged, target) {
  const rest = withoutDragged(cols, dragged);
  if (target.insert) rest.splice(target.col, 0, [dragged]);
  else rest[target.col].splice(target.row, 0, dragged);
  return rest;
}

let bad = 0;
const check = (name, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (!ok) bad++;
  console.log(`${ok ? "ok  " : "FAIL"} ${name}: ${JSON.stringify(got)}${ok ? "" : ` want ${JSON.stringify(want)}`}`);
};

const def = [["calendar"], ["analog", "digital"], ["datecard", "countdown"]];

// sanitized never loses or invents a module, whatever config.json holds.
check("sanitized(undefined)", sanitized(undefined), modules.map(m => [m]));
check("sanitized(default)", sanitized(def), def);
check("sanitized(unknown dropped)", sanitized([["calendar", "weather"], ["analog"]]),
      [["calendar"], ["analog"], ["digital"], ["datecard"], ["countdown"]]);
check("sanitized(duplicate across columns)", sanitized([["analog"], ["analog", "digital"]]),
      [["analog"], ["digital"], ["calendar"], ["datecard"], ["countdown"]]);
check("sanitized(empty column dropped)", sanitized([[], ["calendar"]]).length, 5);
check("sanitized(junk entry ignored)", sanitized(["calendar", ["analog"]])[0], ["analog"]);
// The pre-board config named a module that no longer exists.
// The regression: a saved board that arrives as array-likes rather than real
// Arrays must survive intact, not collapse to one module per column.
const arrayLike = list => ({ length: list.length, ...Object.fromEntries(list.map((v, i) => [i, v])) });
check("sanitized(array-like columns survive)",
      sanitized(arrayLike(def.map(arrayLike))), def);

check("sanitized(old flat order migrates)", sanitized([["calendar"], ["clock"], ["datecard"]]),
      [["calendar"], ["datecard"], ["analog"], ["digital"], ["countdown"]]);

// Widths: a column is as wide as its widest member, and the row fills.
const widths = columnWidths(def);
check("three columns fill the width", Math.round(widths.reduce((a, b) => a + b) + spacing * 2), W);
check("calendar column is the widest", widths[0] === Math.max(...widths), true);

// Dropping on the middle of a column joins it; near a seam makes a new one.
const midOfCol1 = widths[0] + spacing + widths[1] / 2;
check("middle of the clocks column joins it",
      dropTarget(def, "countdown", midOfCol1, 10).insert, false);
check("left edge of the first column inserts before it",
      dropTarget(def, "countdown", 5, 10), { col: 0, insert: true });
check("past the right end appends a column",
      dropTarget(def, "countdown", W + 50, 10).insert, true);

// Stacking: dropping low in a two-module column lands under both.
const deep = dropTarget(def, "countdown", midOfCol1, H - 5);
check("dropping low stacks at the bottom", deep.row, 2);
check("calendar joins the clocks column",
      applyDrop(def, "calendar", dropTarget(def, "calendar", 300, 10)).some(c => c.length === 3), true);

// Every drag anywhere on the board keeps exactly the five modules, once each.
for (const dragged of modules) {
  for (let cx = -20; cx <= W + 20; cx += 23) {
    for (let cy = 0; cy <= H; cy += 57) {
      const next = applyDrop(def, dragged, dropTarget(def, dragged, cx, cy));
      const flat = next.flat();
      if (flat.length !== modules.length || [...flat].sort().join() !== [...modules].sort().join() || next.some(c => c.length === 0)) {
        console.log(`FAIL board broken dragging ${dragged} to ${cx},${cy}: ${JSON.stringify(next)}`);
        bad++;
      }
    }
  }
}
console.log(bad ? `\n${bad} fallos` : "\ntodo ok");
