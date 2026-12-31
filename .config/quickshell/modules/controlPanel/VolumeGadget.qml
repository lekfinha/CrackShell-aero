import QtQuick
import qs.config
import qs.services
import qs.widgets

// The volume row as the Volume Control gadget drew it: a speaker cone on
// dark glass and a ramp of bars that lights up to the level. The cone mutes;
// drag or scroll the ramp to set it.
Item {
    id: root

    implicitHeight: 66

    BorderImage {
        anchors.fill: parent
        source: Skins.assets + "gadgets/volume.png"
        border {
            left: 10
            right: 10
            top: 10
            bottom: 10
        }
    }

    Item {
        id: cone

        property bool hovered: coneArea.containsMouse

        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 44
        implicitWidth: width
        implicitHeight: height

        Image {
            anchors.fill: parent
            source: Skins.assets + "gadgets/speaker.png"
            smooth: true
            opacity: Audio.muted ? 0.35 : 1
            scale: coneArea.pressed ? 0.94 : 1
        }

        Icon {
            visible: Audio.muted
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            name: "common/circle-x"
            size: 18
        }

        MouseArea {
            id: coneArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Audio.toggleMuted()
        }
    }

    Tooltip {
        target: cone
        text: Strings.tr(Audio.muted ? "audio.unmute" : "audio.mute")
    }

    Text {
        anchors.left: ramp.left
        anchors.top: parent.top
        anchors.topMargin: 8
        text: Strings.tr("media.volume") + ": " + Math.round(Audio.volume) + "%"
        color: "#e8f1f5"
        font.pixelSize: 12
    }

    Row {
        id: ramp

        readonly property int bars: 24

        anchors.left: cone.right
        anchors.leftMargin: 14
        anchors.right: skinButton.left
        anchors.rightMargin: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        height: 28
        spacing: 2

        Repeater {
            model: ramp.bars

            Rectangle {
                required property int index

                width: (ramp.width - ramp.spacing * (ramp.bars - 1)) / ramp.bars
                height: 4 + (ramp.height - 4) * index / (ramp.bars - 1)
                anchors.bottom: parent.bottom
                color: "#f2f8fb"
                opacity: index < Math.round(Audio.volume / 100 * ramp.bars) ? (Audio.muted ? 0.45 : 1) : 0.16
            }
        }
    }

    MouseArea {
        anchors.fill: ramp
        cursorShape: Qt.PointingHandCursor

        function apply(x) {
            Audio.setVolume(Math.max(0, Math.min(1, x / width)) * 100);
        }

        onPressed: mouse => apply(mouse.x)
        onPositionChanged: mouse => apply(mouse.x)
        onWheel: wheel => Audio.setVolume(Audio.volume + (wheel.angleDelta.y > 0 ? 2 : -2))
    }

    PanelIconButton {
        id: skinButton
        anchors.right: mixer.left
        anchors.verticalCenter: parent.verticalCenter
        iconName: "search/image"
        iconSize: 16
        padding: 5
        onClicked: Settings.skins.volume = Skins.gadgetVolume ? "plain" : "gadget"
    }

    Tooltip {
        target: skinButton
        text: Strings.tr("audio.skin")
    }

    PanelIconButton {
        id: mixer
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        iconName: "media/sliders-horizontal"
        iconSize: 18
        padding: 6
        onClicked: Audio.openMixer()
    }

    Tooltip {
        target: mixer
        text: Strings.tr("audio.mixer")
    }
}
