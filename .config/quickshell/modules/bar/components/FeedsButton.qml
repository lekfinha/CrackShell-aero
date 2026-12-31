import QtQuick

import qs.config
import qs.modules.feeds
import qs.services
import qs.widgets

// Opens the feed sidebar; a dot says there is something new in it.
BarButtonBase {
    id: root

    checked: sidebar.panelOpen
    tooltipText: Feeds.unseen > 0 ? Strings.tr("feeds.title") + " \u00b7 " + Strings.tr("feeds.new").replace("%1", Feeds.unseen) : Strings.tr("feeds.title")
    onClicked: sidebar.panelOpen = !sidebar.panelOpen

    Icon {
        name: "network/rss"
        size: 16

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: -2
            visible: Feeds.unseen > 0
            width: 7
            height: 7
            radius: 3.5
            color: Colors.md3.primary
            border.color: Colors.md3.surface
        }
    }

    FeedsSidebar {
        id: sidebar
        onDismissRequested: sidebar.panelOpen = false
    }
}
