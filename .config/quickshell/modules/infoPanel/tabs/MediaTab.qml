import QtQuick
import "media"
import qs.config
import qs.services
import qs.modules.infoPanel

Item {
    id: root

    anchors.fill: parent

    readonly property int artworkSize: 160
    readonly property int extraActionsRightMargin: 12
    readonly property int blockSpacing: 30
    readonly property int innerSpacing: 8
    readonly property int extraActionsWidth: 64

    // Which full-screen view is up, if any: "" | "visualizer" | "artwork".
    property string overlay: ""

    // Nothing on the card but the visualisation. Until the panel closes.
    property bool bare: false
    onTabShownChanged: if (!tabShown)
        bare = false

    // "default" — the cover-and-controls card — or one of `skins` below.
    readonly property string skin: Skins.mediaSkin

    MediaFullscreen {
        mode: root.overlay
        onDismissed: root.overlay = ""
    }

    // cava captures audio, so it has no business running unless a
    // spectrum is actually on screen. `visible` alone was never that:
    // every tab stays visible and is parked off-screen by x, so this said
    // true with the panel shut — cava kept an input stream open for as
    // long as anything was playing.
    // Is this tab actually in front of someone? Every tab in this panel
    // stays visible and is parked off-screen by x, so `visible` alone is
    // never the answer.
    readonly property bool tabShown: InfoPanel.panelOpen && (InfoPanel.tabModel[InfoPanel.currentIndex]?.id ?? "") === "media"

    // The full-screen view is this tab too, even though the panel is what
    // owns it.
    readonly property bool visualiserShown: root.tabShown || root.overlay === "visualizer"

    Binding {
        target: Visualizer
        property: "tabVisible"
        value: root.visualiserShown
    }

    readonly property bool spectrumShown: {
        if (!InfoPanel.panelOpen)
            return false;
        if ((InfoPanel.tabModel[InfoPanel.currentIndex]?.id ?? "") !== "media")
            return false;
        if (root.skin === "headspace")
            return (Settings.media.headspaceScreen ?? "info") === "spectrum";
        // Goo and Nature have no "iris" and show the spectrum instead.
        if (["cerulean", "optik", "goo", "nature"].includes(root.skin))
            return Settings.media.skinScreen !== "cover" && (Settings.media.skinScreen !== "iris" || root.skin === "goo" || root.skin === "nature");
        if (root.skin === "half-life-2" || root.skin === "nfs")
            return false;
        return Cava.mode === "ring" || Cava.mode === "bars";
    }

    Binding {
        target: Cava
        property: "tabVisible"
        value: root.spectrumShown
    }

    // The visualisation is the tab's background whatever skin is on: a
    // skin changes the player in the middle, not what's behind it.
    BlurredBackground {
        anchors.fill: parent
        // No point capturing a window for a card nobody is looking at.
        active: root.tabShown
    }

    AudioVisualizerBars {
        anchors.fill: parent
        visible: !root.bare && !root.skins[root.skin] && Cava.mode === "bars"
    }

    // Clicking the visualisation itself opens it full screen. Declared
    // before the controls so they get the click first — everything below
    // this either has its own MouseArea or is text, and the text that
    // should do something on a click (the metadata) has one too.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        // The middle button clears the card, and brings it all back.
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                root.bare = !root.bare;
            else
                root.overlay = "visualizer";
        }
    }

    // Loaded by name, so only the one being worn has its art in memory.
    readonly property var skins: ({
            "headspace": headspace,
            "cerulean": cerulean,
            "half-life-2": halfLife,
            "goo": goo,
            "nfs": nfs,
            "optik": optik,
            "nature": nature
        })

    Component {
        id: headspace
        HeadspaceSkin {
            onVisualiserRequested: root.overlay = "visualizer"
        }
    }
    Component {
        id: cerulean
        CeruleanSkin {
            onVisualiserRequested: root.overlay = "visualizer"
        }
    }
    Component {
        id: halfLife
        HalfLifeSkin {
            onVisualiserRequested: root.overlay = "visualizer"
        }
    }
    Component {
        id: goo
        GooSkin {
            onVisualiserRequested: root.overlay = "visualizer"
        }
    }
    Component {
        id: nfs
        NfsSkin {
            onVisualiserRequested: root.overlay = "visualizer"
            onArtworkRequested: root.overlay = "artwork"
        }
    }
    Component {
        id: optik
        OptikSkin {
            onVisualiserRequested: root.overlay = "visualizer"
        }
    }
    Component {
        id: nature
        NatureSkin {
            onVisualiserRequested: root.overlay = "visualizer"
        }
    }

    Loader {
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            right: extraActions.left
            margins: 6
        }
        visible: !root.bare
        sourceComponent: root.skins[root.skin] ?? null
    }

    // Side buttons stay put too — volume, players, output, visualiser and
    // settings belong to the tab, not to a skin.
    ExtraActionsColumn {
        id: extraActions

        cardItem: root
        visible: !root.bare

        anchors {
            right: parent.right
            rightMargin: root.extraActionsRightMargin
            verticalCenter: parent.verticalCenter
        }
    }

    Column {
        id: infoColumn

        visible: !root.bare && !root.skins[root.skin]
        width: 260
        spacing: root.innerSpacing

        anchors {
            right: extraActions.left
            rightMargin: root.blockSpacing
            verticalCenter: parent.verticalCenter
        }

        MetadataSection {
            width: parent.width
        }

        GeneralControls {
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Seekbar {
            width: parent.width
        }
    }

    // Region between the left edge and the metadata column.
    // The artwork is centered within this space.
    Item {
        id: artworkRegion

        visible: !root.bare && !root.skins[root.skin]
        width: ringVisualizer.implicitWidth
        height: root.height

        anchors {
            left: parent.left
            right: infoColumn.left
            top: parent.top
            bottom: parent.bottom
        }

        ArtworkVisualizer {
            size: root.artworkSize

            anchors.centerIn: parent

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.overlay = "artwork"
            }
        }

        AudioVisualizerRing {
            id: ringVisualizer
            anchors.centerIn: parent
            visible: Cava.mode === "ring"
            // Just clear of the cover's corners, which is what the square
            // sleeve's bounding circle comes to.
            innerRadius: root.artworkSize / 2 + 6
        }
    }
}
