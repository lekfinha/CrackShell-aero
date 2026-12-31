// The source-picking and task-filtering behind services/SuperProductivity.qml.
//
//     node checks/superproductivity.js
//
// Runs the real functions out of services/superproductivity.js — that file
// is written to load both under QML and under node, so this is not a copy
// of the logic that can drift out of step with it.
//
// What's worth checking here is everything that depends on a file nobody
// can see from the shell: which of two differently-shaped sources gets
// read, whether a `pf_2__`-prefixed sync file parses at all, where the
// today/overdue line falls, and that a truncated file degrades to "no
// tasks" instead of throwing somewhere a QML binding can't catch it.

const SP = require("../services/superproductivity.js");

let bad = 0;
const check = (name, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (!ok) bad++;
  console.log(`${ok ? "ok  " : "FAIL"} ${name}: ${JSON.stringify(got)}${ok ? "" : ` want ${JSON.stringify(want)}`}`);
};

// ---- source selection -------------------------------------------------
//
// Input is `find`'s output: "<epoch seconds>\t<path>" per line.

const SYNC = "/home/u/Documentos/Tasks/sync-data.json";
const BACKUPS = [
  "1765000000.0\t/home/u/.config/superProductivity/backups/2026-12-05_043352.json",
  "1765900000.0\t/home/u/.config/superProductivity/backups/2026-12-15_000030.json",
  "1765800000.0\t/home/u/.config/superProductivity/backups/2026-12-14_202527.json"
].join("\n");

// Backups only: newest mtime wins, not whichever find happened to list
// first (it lists in directory order, which is insertion order, not time).
check("backups only -> newest backup",
      SP.pickSource(BACKUPS, SYNC).path,
      "/home/u/.config/superProductivity/backups/2026-12-15_000030.json");

check("backups only -> kind", SP.pickSource(BACKUPS, SYNC).kind, "backup");

// The sync file wins even when a backup is newer: SP writes the sync file
// live and the backups only on app events, so a newer backup still means
// older data.
check("sync present -> sync wins over newer backup",
      SP.pickSource("1700000000.0\t" + SYNC + "\n" + BACKUPS, SYNC).path,
      SYNC);

check("sync present -> kind", SP.pickSource("1700000000.0\t" + SYNC + "\n" + BACKUPS, SYNC).kind, "sync");

// The setting may point at the sync folder instead of the file itself.
check("syncPath as folder -> newest json in it",
      SP.pickSource(["1700000000.0\t/home/u/Documentos/Tasks/sync-data.json",
                     "1700000001.0\t/home/u/Documentos/Tasks/other.json",
                     BACKUPS].join("\n"),
                    "/home/u/Documentos/Tasks").path,
      "/home/u/Documentos/Tasks/other.json");

// Nothing anywhere: `available` has to go false rather than this throwing.
check("nothing found -> null", SP.pickSource("", SYNC), null);
check("find errored, no output -> null", SP.pickSource(undefined, SYNC), null);

// ---- parsing: two shapes, one of them not even plain JSON ---------------

const model = {
  task: {
    entities: {
      a: { id: "a", title: "Overdue", isDone: false, dueDay: "2026-12-14", projectId: "p1", tagIds: ["t1"] },
      b: { id: "b", title: "Today", isDone: false, dueDay: "2026-12-19", projectId: "p1", tagIds: [] },
      c: { id: "c", title: "Later", isDone: false, dueDay: "2026-12-25", projectId: "p2", tagIds: [] },
      d: { id: "d", title: "No due date", isDone: false, projectId: "p2", tagIds: [] },
      e: { id: "e", title: "Done today", isDone: true, dueDay: "2026-12-19", projectId: "p1", tagIds: [] }
    }
  },
  project: { ids: ["p1", "p2"], entities: { p1: { id: "p1", title: "Linux" }, p2: { id: "p2", title: "Misc" } } },
  tag: { ids: ["t1"], entities: { t1: { id: "t1", title: "teoria" } } }
};

// The real sync file: model under `state`, behind a literal `pf_2__`
// marker. Parsing must not assume the file starts with "{" — nor that the
// marker is exactly six characters, since the 2 looks like a version.
const syncText = "pf_2__" + JSON.stringify({ version: 2, syncVersion: 56, lastModified: 1797291294536, state: model });
// A backup: the same model at the top level, plain JSON.
const backupText = JSON.stringify(model);

check("sync shape parses", SP.parseTasks(syncText).tasks.length, 5);
check("backup shape parses", SP.parseTasks(backupText).tasks.length, 5);
check("future marker version still parses", SP.parseTasks("pf_7__" + backupText).tasks.length, 5);

const parsed = SP.parseTasks(syncText).tasks.find(t => t.id === "a");
check("project title resolved", parsed.projectName, "Linux");
check("tag titles resolved", parsed.tagNames, ["teoria"]);
check("missing dueDay -> empty string, not undefined",
      SP.parseTasks(syncText).tasks.find(t => t.id === "d").dueDay, "");

check("undone excludes done", SP.filterUndone(SP.parseTasks(syncText).tasks).map(t => t.id), ["a", "b", "c", "d"]);

// ---- today / overdue across the date boundary ---------------------------
//
// dueDay and the "today" string are both "YYYY-MM-DD", compared as
// strings, so this is the same answer in any timezone and across a DST
// change — the trap countdown-days.js exists for.

const tasks = SP.parseTasks(syncText).tasks;
const todayIds = d => SP.filterToday(tasks, d).map(t => t.id).sort();

check("on the due day, it counts",            todayIds("2026-12-19"), ["a", "b"]);
check("day before, it doesn't",               todayIds("2026-12-18"), ["a"]);
check("day after, still counts (overdue)",    todayIds("2026-12-20"), ["a", "b"]);
check("everything overdue eventually",        todayIds("2027-01-01"), ["a", "b", "c"]);
check("before anything is due",               todayIds("2026-01-01"), []);
check("a done task is never in today",        SP.filterToday(tasks, "2026-12-19").some(t => t.done), false);
check("no due date is never in today",        SP.filterToday(tasks, "2027-01-01").some(t => t.id === "d"), false);

// ---- malformed and missing ----------------------------------------------
//
// Neither source is written atomically, so a read can land mid-write.
// Every one of these has to come back as an empty list with an error, and
// none of them may throw: this runs inside a QML signal handler where an
// exception takes the binding (and the user's bar) with it.

const degrades = (name, input) => {
  let result;
  try {
    result = SP.parseTasks(input);
  } catch (e) {
    check(name, "threw: " + e, "no tasks, no throw");
    return;
  }
  check(name, [result.tasks.length, result.error.length > 0], [0, true]);
};

degrades("truncated mid-write", syncText.slice(0, Math.floor(syncText.length / 2)));
degrades("marker only, no JSON yet", "pf_2__");
degrades("empty file", "");
degrades("not SP data at all", '{"hello":"world"}');
degrades("task slice without entities", '{"state":{"task":{}}}');
degrades("null", null);
degrades("array where an object belongs", "[1,2,3]");

// `state.task.entities` present but its contents junk — SP has shipped
// schema migrations before, so a stray null in there is plausible.
const junk = SP.parseTasks('{"state":{"task":{"entities":{"a":null,"b":{"title":"real"}}}}}');
check("junk entity skipped, real one kept", junk.tasks.map(t => t.title), ["real"]);

// ---- array-shaped-but-not-an-Array --------------------------------------
//
// JsonAdapter and FileView hand back values where Array.isArray() returns
// false; this has bitten the codebase twice. list() copies by index, so
// anything with a numeric length works.

const fakeArray = { length: 2, 0: { id: "x", done: false, dueDay: "2026-12-01" }, 1: { id: "y", done: true, dueDay: "2026-12-01" } };
check("Array.isArray lies about the fixture", Array.isArray(fakeArray), false);
check("filterToday handles it anyway", SP.filterToday(fakeArray, "2026-12-19").map(t => t.id), ["x"]);
check("filterUndone handles it anyway", SP.filterUndone(fakeArray).map(t => t.id), ["x"]);
check("tagIds as a fake array", SP.parseTasks(JSON.stringify({
  task: { entities: { a: { id: "a", title: "t", tagIds: { length: 1, 0: "t1" } } } },
  tag: { entities: { t1: { title: "teoria" } } }
})).tasks[0].tagNames, ["teoria"]);

// ---- the user's real files, when they're there ---------------------------
//
// Reads whatever is actually on this machine. Skipped silently elsewhere —
// a check that fails on someone else's laptop is a check people stop
// running.

const fs = require("fs");
const os = require("os");
const path = require("path");

const realSync = path.join(os.homedir(), "Documentos/Tasks/sync-data.json");
if (fs.existsSync(realSync)) {
  const real = SP.parseTasks(fs.readFileSync(realSync, "utf8"));
  check("real sync file parses", [real.error, real.tasks.length > 0], ["", true]);
  console.log(`     ${real.tasks.length} tasks, ${SP.filterUndone(real.tasks).length} undone, ` +
              `${SP.filterToday(real.tasks, new Date().toISOString().slice(0, 10)).length} due today/overdue`);
}

const realBackups = path.join(os.homedir(), ".config/superProductivity/backups");
if (fs.existsSync(realBackups)) {
  const listing = fs.readdirSync(realBackups).filter(f => f.endsWith(".json"))
    .map(f => `${fs.statSync(path.join(realBackups, f)).mtimeMs / 1000}\t${path.join(realBackups, f)}`).join("\n");
  const picked = SP.pickSource(listing, "/nonexistent");
  const real = SP.parseTasks(fs.readFileSync(picked.path, "utf8"));
  check("real newest backup parses", [real.error, real.tasks.length > 0], ["", true]);
  console.log(`     ${path.basename(picked.path)}: ${real.tasks.length} tasks`);
}


// The three bands the pad pages between must be disjoint and must together
// account for every undone task that has a due date.
{
  const band = [
    { id: "a", title: "a", done: false, dueDay: "2026-12-18" },
    { id: "b", title: "b", done: false, dueDay: "2026-12-19" },
    { id: "c", title: "c", done: false, dueDay: "2026-12-20" },
    { id: "d", title: "d", done: false, dueDay: "" },
    { id: "e", title: "e", done: true, dueDay: "2026-12-19" }
  ];
  const today = "2026-12-19";
  const over = SP.filterOverdue(band, today).map(t => t.id);
  const due = SP.filterDueOn(band, today).map(t => t.id);
  const up = SP.filterUpcoming(band, today).map(t => t.id);
  check("overdue is strictly before today", over, ["a"]);
  check("due today is exactly today", due, ["b"]);
  check("upcoming is strictly after today", up, ["c"]);
  check("the three bands never overlap", over.concat(due, up).length, new Set(over.concat(due, up)).size);
  check("a task with no due date is in none of them", over.concat(due, up).includes("d"), false);
  check("a done task is in none of them", over.concat(due, up).includes("e"), false);
  check("today's union still matches filterToday",
        SP.filterToday(band, today).map(t => t.id).sort(), over.concat(due).sort());
  check("upcoming comes back soonest first",
        SP.filterUpcoming([{ id: "z", done: false, dueDay: "2027-01-05" }, { id: "y", done: false, dueDay: "2026-12-25" }], today).map(t => t.id),
        ["y", "z"]);
}

console.log(bad === 0 ? "\nall ok" : `\n${bad} FAILED`);
process.exit(bad === 0 ? 0 : 1);
