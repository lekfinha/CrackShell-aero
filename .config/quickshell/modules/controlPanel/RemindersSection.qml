import QtQuick

import qs.config
import qs.services
import qs.widgets
import "reminders"

// RemindersSection
// -----------------
// Fills whatever fixed-height space ControlPanel gives it (the "bottom
// part, using a fixed size" requirement) — ReminderList scrolls
// internally within that space, ReminderFooter stays pinned to the
// bottom below it. NewReminderPopup opens on top when the footer's +
// button is clicked.
//
// The backdrop is a sticky pad, not a surface_container rectangle: a
// BorderImage of the art in Skins.reminderPadSource. BorderImage rather
// than Image because the pad's stack of sheets, curled bottom edge and
// cast shadow all have to keep their size while the flat middle takes
// the stretch — the art is 328x295 and the section is about 324x300, so
// in practice the middle stretches by a couple of percent and the
// slicing never shows.
//
// Everything inside sits in `paper`, inset past the transparent margins
// the art leaves for its shadow (right) and sheet stack (bottom).
// Writing into those reads as text falling off the pad.

Item {
    id: root

    property bool creatingReminder: false

    // The pad pages rather than scrolls through everything: it is a fixed
    // 300px of paper, and making it taller would warp the sheet texture.
    // Pages hold the three date bands plus the shell's own local
    // reminders, which keep their own row because they can be ticked off
    // here and a Super Productivity task can't.
    readonly property var pages: [
        {
            key: "overdue",
            tasks: SuperProductivity.overdueGroups
        },
        {
            key: "today",
            tasks: SuperProductivity.dueTodayGroups
        },
        {
            key: "upcoming",
            tasks: SuperProductivity.upcomingGroups
        },
        {
            key: "local",
            tasks: null
        }
    ]

    property int pageIndex: 0
    readonly property var page: root.pages[Math.max(0, Math.min(root.pages.length - 1, root.pageIndex))]

    // Set while drilled into one task's subtasks; null at the top level.
    property var openTask: null

    function step(delta) {
        root.openTask = null;
        root.pageIndex = (root.pageIndex + delta + root.pages.length) % root.pages.length;
    }

    PaperPad {
        anchors.fill: parent
    }

    Item {
        id: paper
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 22
        anchors.topMargin: 14
        anchors.bottomMargin: 26

        // The local reminders keep the original list; the task pages use
        // their own read-only rows.
        ReminderList {
            id: list
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: footer.top
            visible: root.page.key === "local" && !root.openTask
        }

        TaskList {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: footer.top
            visible: !list.visible

            tasks: root.openTask ? SuperProductivity.childrenOf(root.openTask.id) : (root.page.tasks ?? [])
            heading: root.openTask ? root.openTask.title : ""
            onOpened: task => root.openTask = task
            onBack: root.openTask = null
        }

        // A rule between the list and the footer. It gives a row clipped
        // mid-glyph by the scroll something to be cut against, so it reads
        // as a line on the page rather than a printing fault — more
        // noticeable on paper than on the grey panel it replaced, though
        // the clipping itself is older than the pad. Always drawn, not only
        // while overflowing: a rule above the footer is how the page looks
        // either way, and ReminderList doesn't surface its content height.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: footer.top
            height: 1
            color: Skins.padRule
        }

        ReminderFooter {
            id: footer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            onAddRequested: root.creatingReminder = true

            pageLabel: root.openTask ? Strings.tr("rem.subtasks") : Strings.tr("rem.page." + root.page.key)
            count: root.openTask ? SuperProductivity.childrenOf(root.openTask.id).length : (root.page.tasks ? root.page.tasks.length : Reminders.count)
            canAdd: root.page.key === "local" && !root.openTask

            onPrevious: root.step(-1)
            onNext: root.step(1)
        }
    }

    NewReminderPopup {
        id: newReminderPopup
        open: root.creatingReminder
        onDismissRequested: root.creatingReminder = false
    }
}
