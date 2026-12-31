import QtQuick
import Quickshell.Io

import qs.config

// The slide show gadget, without its frame: the photos of a folder, shuffled.
// Click for the next one, right click to choose the folder.
Item {
    id: root

    readonly property string folder: Settings.timeTab.photoFolder
    property var photos: []
    property int index: 0

    function step() {
        if (root.photos.length > 1)
            root.index = (root.index + 1) % root.photos.length;
    }

    // The command is put together here: as a binding it would still hold the
    // old folder when this runs.
    // ponytail: 500 of them, picked at random, is a slide show's worth.
    function load() {
        list.running = false;
        root.photos = [];
        if (root.folder === "")
            return;
        list.command = ["sh", "-c", 'find -L "$1" -maxdepth 4 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) 2>/dev/null | shuf -n 500', "sh", root.folder];
        list.running = true;
    }

    onFolderChanged: load()
    Component.onCompleted: load()

    Process {
        id: list

        stdout: StdioCollector {
            onStreamFinished: {
                root.index = 0;
                root.photos = text.split("\n").filter(p => p !== "");
            }
        }
    }

    Process {
        id: pick

        command: ["zenity", "--file-selection", "--directory", "--title=" + Strings.tr("time.photo.choose")]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "")
                Settings.timeTab.photoFolder = text.replace(/\n$/, "")
        }
    }

    Timer {
        interval: Math.max(3, Settings.timeTab.photoSeconds) * 1000
        repeat: true
        running: root.visible && root.photos.length > 1
        onTriggered: root.step()
    }

    // The one coming in is only shown once it has loaded, over the last one.
    Image {
        id: shown

        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(900, 900)
        autoTransform: true
        asynchronous: true
        cache: false
        opacity: 1 - coming.opacity
    }

    Image {
        id: coming

        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(900, 900)
        autoTransform: true
        asynchronous: true
        cache: false
        opacity: 0
        source: root.photos.length > 0 ? "file://" + root.photos[root.index].split("/").map(encodeURIComponent).join("/") : ""
        onStatusChanged: {
            if (status === Image.Ready)
                fade.restart();
            else if (status === Image.Error)
                skip.restart();
        }
        onSourceChanged: {
            fade.stop();
            opacity = 0;
        }
    }

    // A file that isn't really a picture: on to the next, not in a tight loop.
    Timer {
        id: skip
        interval: 500
        onTriggered: root.step()
    }

    SequentialAnimation {
        id: fade

        NumberAnimation {
            target: coming
            property: "opacity"
            to: 1
            duration: 500
        }
        ScriptAction {
            script: shown.source = coming.source
        }
    }

    Text {
        anchors.fill: parent
        visible: root.photos.length === 0 && !list.running
        text: Strings.tr(root.folder === "" ? "time.photo.choose" : "time.photo.none")
        color: Colors.md3.on_surface
        style: Text.Raised
        styleColor: "#80000000"
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: 13
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton || root.photos.length === 0)
                pick.running = true;
            else
                root.step();
        }
    }
}
