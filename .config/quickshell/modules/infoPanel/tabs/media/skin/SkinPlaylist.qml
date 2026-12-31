import QtQuick
import qs.config
import qs.services

// The player's own queue when it publishes one, what has been playing when
// it doesn't. See Queue.
Item {
    id: root

    property color ink: "white"
    property color currentInk: ink
    property color faintInk: "#b5e08a"
    property color headingColor: "#77CE07"
    property color currentColor: "#4a9a08"
    property color hoverColor: "#357a05"
    property string fontFamily: "Verdana"
    property int fontSize: 9

    Binding {
        target: Queue
        property: "watched"
        value: root.visible
    }

    Text {
        id: heading
        x: 8
        y: 5
        width: parent.width - 16
        elide: Text.ElideRight
        text: Strings.tr(Queue.live ? "skin.queue" : "skin.recent")
        color: root.headingColor
        font.family: root.fontFamily
        font.pixelSize: root.fontSize
        font.bold: true
    }

    Text {
        anchors.centerIn: parent
        visible: Queue.items.length === 0
        text: Strings.tr("media.nothing")
        color: root.headingColor
        font.family: root.fontFamily
        font.pixelSize: root.fontSize
    }

    ListView {
        id: list

        anchors {
            fill: parent
            topMargin: root.fontSize + 10
            bottomMargin: 4
            leftMargin: 5
            rightMargin: 5
        }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Queue.items

        // Keeps the song that's on in sight.
        currentIndex: Queue.currentIndex
        highlightMoveDuration: 200

        delegate: Rectangle {
            id: row

            required property int index
            required property var modelData

            readonly property bool current: index === Queue.currentIndex
            readonly property bool playable: !current && Queue.canPlay(modelData)

            width: ListView.view.width
            height: root.fontSize + 5
            color: current ? root.currentColor : rowArea.containsMouse && playable ? root.hoverColor : "transparent"

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.right: time.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: row.modelData.artist ? row.modelData.artist + " - " + row.modelData.title : row.modelData.title
                color: row.current ? root.currentInk : root.ink
                font.family: root.fontFamily
                font.pixelSize: root.fontSize
            }

            Text {
                id: time
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.length > 0 ? Math.floor(row.modelData.length / 60) + ":" + String(Math.floor(row.modelData.length % 60)).padStart(2, "0") : ""
                color: row.current ? root.currentInk : root.faintInk
                font.family: root.fontFamily
                font.pixelSize: root.fontSize
            }

            MouseArea {
                id: rowArea
                anchors.fill: parent
                hoverEnabled: true
                enabled: row.playable
                cursorShape: Qt.PointingHandCursor
                onClicked: Queue.play(row.modelData)
            }
        }
    }
}
