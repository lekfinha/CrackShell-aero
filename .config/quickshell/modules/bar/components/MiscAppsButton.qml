import QtQuick
import Quickshell
import qs.widgets
import qs.config
import qs.services
import qs.modules.miscApps

BarButtonBase {
    id: root
    checked: popup.open
    tooltipText: Strings.tr("bar.tools")

    onClicked: popup.open = !popup.open

    Icon {
        visible: !Mining.running || !Skins.has("media/mining.gif")
        name: Mining.running ? "common/coins" : "common/apps"
        size: 16
    }

    // At work: it takes the pointer now and then, so it has to be seen.
    AnimatedImage {
        visible: Mining.running && Skins.has("media/mining.gif")
        playing: visible && Mining.state !== "hidden"
        source: visible ? Quickshell.shellDir + "/assets/icons/media/mining.gif" : ""
        height: 22
        width: 21
        fillMode: Image.PreserveAspectFit
    }

    MiscAppsPanel {
        id: popup
        open: false
        onDismissRequested: open = false

        target: root
    }
}
