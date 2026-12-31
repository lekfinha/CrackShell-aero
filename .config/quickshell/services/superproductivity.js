// Super Productivity data handling — the parts worth testing, kept out of
// the QML so checks/superproductivity.js can run them under plain node.
//
// Imported by services/SuperProductivity.qml as:
//     import "superproductivity.js" as SPData
// and by the check via require(). Pure functions only: no QML types, no fs,
// nothing that cares which of the two it is running inside.

// Values coming back from FileView/JsonAdapter are not always real JS
// Arrays — Array.isArray() has lied twice in this codebase. Everything that
// walks a list goes through here and copies by index instead.
function list(value) {
    if (!value || typeof value.length !== "number")
        return [];
    const out = [];
    for (let i = 0; i < value.length; i++)
        out.push(value[i]);
    return out;
}

// The two sources genuinely differ in shape:
//   sync file (sync-data.json) — model under `state`, with sync bookkeeping
//                                (version, vectorClock, lastModified, ...)
//                                at the top level.
//   backup    (backups/*.json)  — model at the top level.
// Rather than branching on which file we read, this just looks in both
// places. If a future sync format nests it somewhere else again, this is
// the one function to teach about it.
function modelRoot(data) {
    if (!data || typeof data !== "object")
        return null;
    if (data.task && data.task.entities)
        return data;
    const wrappers = ["state", "mainModelData", "data", "main"];
    for (let i = 0; i < wrappers.length; i++) {
        const inner = data[wrappers[i]];
        if (inner && inner.task && inner.task.entities)
            return inner;
    }
    return null;
}

// `find <syncTarget> <backupDir> -maxdepth 1 -name "*.json" -printf "%T@\t%p\n"`
// output -> { path, kind, mtime } for the file to read, or null.
//
// The sync file always wins, however old: Super Productivity writes it
// live, the backups only on app events. Within either group the newest
// mtime wins, which is what makes the backup folder usable at all — it
// holds every backup ever taken.
//
// syncTarget may be the sync file itself or a folder containing it; both
// are accepted so the setting can be pointed at either.
function pickSource(findOutput, syncTarget) {
    const target = String(syncTarget || "").replace(/\/+$/, "");
    let sync = null;
    let backup = null;

    const lines = String(findOutput || "").split("\n");
    for (let i = 0; i < lines.length; i++) {
        const tab = lines[i].indexOf("\t");
        if (tab < 0)
            continue;
        const mtime = parseFloat(lines[i].slice(0, tab));
        const path = lines[i].slice(tab + 1).trim();
        if (!path || !isFinite(mtime))
            continue;

        const isSync = !!target && (path === target || path.indexOf(target + "/") === 0);
        const best = isSync ? sync : backup;
        if (!best || mtime > best.mtime) {
            const entry = {
                path: path,
                kind: isSync ? "sync" : "backup",
                mtime: mtime
            };
            if (isSync)
                sync = entry;
            else
                backup = entry;
        }
    }

    return sync || backup;
}

// JSON text -> { tasks, error }. Never throws: a half-written file (neither
// source is written atomically) or a shape we don't know yet has to degrade
// to "no tasks", not take the shell's bar down.
//
// sync-data.json is not plain JSON — it is prefixed with a literal
// `pf_2__` marker before the opening brace, where the 2 looks like a format
// version. Hence "everything before the first {" rather than a fixed
// number of characters to drop.
//
// Subtasks (parentId set) are kept but flagged, so a panel can either nest
// them or drop them. Super Productivity shows a subtask's due date on the
// parent, and ~140 of the 203 undone tasks here are subtasks, so dropping
// them silently would be the wrong default to bake in this low.
function parseTasks(jsonText) {
    let data;
    try {
        if (typeof jsonText === "string") {
            const brace = jsonText.indexOf("{");
            if (brace < 0)
                return {
                    tasks: [],
                    error: "no JSON object in file"
                };
            data = JSON.parse(jsonText.slice(brace));
        } else {
            data = jsonText;
        }
    } catch (e) {
        return {
            tasks: [],
            error: "invalid JSON: " + e
        };
    }

    const model = modelRoot(data);
    if (!model)
        return {
            tasks: [],
            error: "no task.entities in file"
        };

    const projectTitles = titleMap(model.project);
    const tagTitles = titleMap(model.tag);

    const entities = model.task.entities || {};
    const ids = Object.keys(entities);
    const tasks = [];

    for (let i = 0; i < ids.length; i++) {
        const t = entities[ids[i]];
        if (!t || typeof t !== "object")
            continue;

        const tagIds = list(t.tagIds);
        const tagNames = [];
        for (let j = 0; j < tagIds.length; j++)
            tagNames.push(tagTitles[tagIds[j]] || tagIds[j]);

        tasks.push({
            id: t.id || ids[i],
            title: t.title || "",
            done: !!t.isDone,
            dueDay: t.dueDay || "",
            deadlineDay: t.deadlineDay || "",
            projectId: t.projectId || "",
            projectName: projectTitles[t.projectId] || "",
            tagNames: tagNames,
            notes: t.notes || "",
            timeEstimate: t.timeEstimate || 0,
            parentId: t.parentId || "",
            isSubTask: !!t.parentId,
            created: t.created || 0,
            doneOn: t.doneOn || 0
        });
    }

    return {
        tasks: tasks,
        error: ""
    };
}

// Super Productivity's `project` / `tag` are @ngrx/entity slices:
// { ids: [...], entities: { id: { title, ... } } }. Only the titles matter
// here. TODAY is a real tag whose title is "Today", which is what makes a
// task show up in the app's Today view — it is not the same thing as
// dueDay, so both end up visible to a consumer.
function titleMap(slice) {
    const out = {};
    const entities = slice && slice.entities;
    if (!entities)
        return out;
    const ids = Object.keys(entities);
    for (let i = 0; i < ids.length; i++)
        out[ids[i]] = (entities[ids[i]] && entities[ids[i]].title) || "";
    return out;
}

// Due today or overdue. dueDay is "YYYY-MM-DD" and todayStr is formatted
// the same way, so this is a string compare — no Date parsing, hence no
// chance of the UTC-midnight off-by-one that bit Weather's forecast dates
// (and nothing to go wrong across a DST boundary either).
function filterToday(tasks, todayStr) {
    const all = list(tasks);
    const out = [];
    for (let i = 0; i < all.length; i++) {
        const t = all[i];
        if (t && !t.done && t.dueDay && t.dueDay <= todayStr)
            out.push(t);
    }
    return out;
}

// Due exactly on the given day. Separate from filterToday, which also
// sweeps up anything older — the panel pages them apart, so it needs the
// three bands to be disjoint.
function filterDueOn(tasks, dayStr) {
    const all = list(tasks);
    const out = [];
    for (let i = 0; i < all.length; i++) {
        const t = all[i];
        if (t && !t.done && t.dueDay && t.dueDay === dayStr)
            out.push(t);
    }
    return out;
}

function filterOverdue(tasks, todayStr) {
    const all = list(tasks);
    const out = [];
    for (let i = 0; i < all.length; i++) {
        const t = all[i];
        if (t && !t.done && t.dueDay && t.dueDay < todayStr)
            out.push(t);
    }
    return out;
}

// Soonest first, so a page of these reads as "what's coming".
function filterUpcoming(tasks, todayStr) {
    const all = list(tasks);
    const out = [];
    for (let i = 0; i < all.length; i++) {
        const t = all[i];
        if (t && !t.done && t.dueDay && t.dueDay > todayStr)
            out.push(t);
    }
    out.sort((a, b) => a.dueDay < b.dueDay ? -1 : a.dueDay > b.dueDay ? 1 : 0);
    return out;
}

// The pad lists parents, not subtasks: two thirds of this user's open
// tasks are subtasks, and a flat list of them loses the context that makes
// them mean anything. A subtask that matches a date band pulls its parent
// into the list instead, deduplicated — so "overdue" answers "which of my
// tasks has something overdue in it", and drilling in says what.
function rollUpToParents(matching, allTasks) {
    const all = list(allTasks);
    const byId = {};
    for (let i = 0; i < all.length; i++)
        if (all[i] && all[i].id)
            byId[all[i].id] = all[i];

    const out = [];
    const seen = {};
    const matches = list(matching);
    for (let i = 0; i < matches.length; i++) {
        const t = matches[i];
        if (!t)
            continue;
        // A subtask whose parent has gone missing is still worth showing —
        // dropping it would hide the task entirely.
        const shown = (t.parentId && byId[t.parentId]) ? byId[t.parentId] : t;
        if (shown.id && seen[shown.id])
            continue;
        if (shown.id)
            seen[shown.id] = true;
        out.push(shown);
    }
    return out;
}

// Derived by parentId rather than read from the parent's own subTaskIds,
// which the task objects don't carry.
function childrenOf(allTasks, parentId) {
    const all = list(allTasks);
    const out = [];
    if (!parentId)
        return out;
    for (let i = 0; i < all.length; i++)
        if (all[i] && all[i].parentId === parentId)
            out.push(all[i]);
    return out;
}

function filterUndone(tasks) {
    const all = list(tasks);
    const out = [];
    for (let i = 0; i < all.length; i++)
        if (all[i] && !all[i].done)
            out.push(all[i]);
    return out;
}

// Dual use: QML imports this file as a JS module (no `module` in scope,
// hence the typeof guard), node requires it.
if (typeof module !== "undefined" && module.exports)
    module.exports = {
        list,
        pickSource,
        parseTasks,
        filterToday,
        filterDueOn,
        filterOverdue,
        filterUpcoming,
        rollUpToParents,
        childrenOf,
        filterUndone
    };
