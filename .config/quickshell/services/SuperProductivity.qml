pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "superproductivity.js" as SPData

// Super Productivity — read-only view of the user's tasks.
// ------------------------------------------------------
// No UI here, and nothing is ever written: every path this touches is
// owned by Super Productivity itself.
//
//     import qs.services
//     SuperProductivity.todayTasks
//
// Where the data comes from
// -------------------------
// SP 20.3.2 keeps its live data in IndexedDB (LevelDB), which QML cannot
// read. Two files on disk mirror it, and this reads whichever is better:
//
//   1. The local-file-sync file, `sync-data.json`, written live by SP's
//      sync provider. Settings.superProductivity.syncPath points at it.
//      Not plain JSON — see parseTasks() in superproductivity.js.
//   2. `~/.config/superProductivity/backups/*.json`, newest one. Written
//      only on app events, so routinely hours stale, but it exists on any
//      machine with SP installed and needs no configuration at all.
//
// The sync file wins whenever it exists; the backup is the fallback that
// makes this work on a fresh setup. The two have different shapes (model
// under `state` vs. at the top level) and superproductivity.js handles
// both, so neither source is special-cased here.
Singleton {
    id: root

    readonly property string syncPath: expand(Settings.superProductivity.syncPath)
    readonly property string backupFolder: expand(Settings.superProductivity.backupFolder)

    // --- read model ----------------------------------------------------

    property bool available: false
    property string errorMessage: ""

    // Absolute path actually being read, and "sync" | "backup" | "" —
    // worth surfacing because the backup being hours old is something a UI
    // may well want to say out loud rather than quietly showing stale
    // tasks as if they were live.
    property string sourcePath: ""
    property string sourceKind: ""

    // Plain JS objects: { id, title, done, dueDay, deadlineDay, projectId,
    // projectName, tagNames, notes, timeEstimate, parentId, isSubTask,
    // created, doneOn }.
    property var tasks: []

    // When the file was last read, i.e. how fresh `tasks` is — not when SP
    // last changed anything.
    property date lastUpdated

    readonly property var undoneTasks: SPData.filterUndone(root.tasks)

    // Due today or overdue. Reads Time.dateTime rather than running its own
    // clock; that ticks every second, but `today` only changes value at
    // midnight and QML doesn't re-notify on an unchanged string, so the
    // filter below re-runs once a day, not once a second.
    readonly property string today: Qt.formatDate(Time.dateTime, "yyyy-MM-dd")
    readonly property var todayTasks: SPData.filterToday(root.undoneTasks, root.today)

    // The three disjoint bands the pad pages between. todayTasks above is
    // the union of the first two and stays for callers that want it.
    readonly property var dueTodayTasks: SPData.filterDueOn(root.undoneTasks, root.today)
    readonly property var overdueTasks: SPData.filterOverdue(root.undoneTasks, root.today)
    readonly property var upcomingTasks: SPData.filterUpcoming(root.undoneTasks, root.today)

    // The same three bands with subtasks rolled up to the task they belong
    // to, which is what a list wants to show: two thirds of the open tasks
    // here are subtasks, and flat they lose the context that gives them
    // meaning. The raw bands above stay for anything that wants the count.
    readonly property var overdueGroups: SPData.rollUpToParents(root.overdueTasks, root.tasks)
    readonly property var dueTodayGroups: SPData.rollUpToParents(root.dueTodayTasks, root.tasks)
    readonly property var upcomingGroups: SPData.rollUpToParents(root.upcomingTasks, root.tasks)

    function childrenOf(taskId) {
        return SPData.childrenOf(root.tasks, taskId);
    }

    // --- source selection ------------------------------------------------

    function expand(path) {
        const p = path || "";
        return p.startsWith("~/") ? Quickshell.env("HOME") + p.slice(1) : p;
    }

    function refresh() {
        scan.running = false;
        scan.running = true;
    }

    Process {
        id: scan

        // One find over both candidates: a file argument matches itself if
        // its name fits -name, a directory is listed. Missing paths just
        // produce a warning on stderr, which is exactly the "sync not set
        // up yet" case and must not stop the backup from being found.
        command: ["find", root.syncPath, root.backupFolder, "-maxdepth", "1", "-name", "*.json", "-printf", "%T@\t%p\n"]

        stdout: StdioCollector {
            onStreamFinished: {
                const picked = SPData.pickSource(text, root.syncPath);
                if (!picked) {
                    root.sourcePath = "";
                    root.sourceKind = "";
                    root.tasks = [];
                    root.available = false;
                    root.errorMessage = "No Super Productivity data found";
                    return;
                }

                root.sourceKind = picked.kind;
                if (root.sourcePath === picked.path)
                    file.reload(); // same file, possibly new contents
                else
                    root.sourcePath = picked.path;
            }
        }
    }

    FileView {
        id: file

        path: root.sourcePath
        watchChanges: true
        onFileChanged: reload()

        onLoaded: {
            const result = SPData.parseTasks(file.text());
            root.tasks = result.tasks;
            root.errorMessage = result.error;
            root.available = result.tasks.length > 0;
            root.lastUpdated = new Date();
        }

        onLoadFailed: error => {
            if (!root.sourcePath)
                return; // nothing picked yet, not a failure worth reporting
            root.tasks = [];
            root.available = false;
            root.errorMessage = "Could not read " + root.sourcePath + " (" + error + ")";
        }
    }

    // Rescans for a better source: the sync file appearing for the first
    // time, or a newer backup being written. FileView's watch covers
    // changes to the file already chosen, but not a file that doesn't
    // exist yet — and watching a directory isn't something FileView does.
    // A find every two minutes is cheaper than caring.
    Timer {
        interval: 2 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // Pointing the setting somewhere else should take effect on save, not
    // on the next tick.
    onSyncPathChanged: root.refresh()
    onBackupFolderChanged: root.refresh()
}
