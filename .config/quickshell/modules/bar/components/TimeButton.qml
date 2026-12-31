import QtQuick
import qs.widgets
import qs.config
import qs.services
import qs.modules.infoPanel

BarButtonBase {
    id: root

    readonly property int timeTabIndex: 3

    readonly property bool plain: Skins.barClock === "text"
    readonly property string format: (plain ? "hh:mm:ss 󰇙 " : "") + "ddd dd MMM"
    property string label: Time.dateTime.toLocaleString(Strings.locale, format)

    tooltipText: Strings.tr("bar.time")

    // Reflect whether the panel is currently open on this tab, so the
    // button gets BarButtonBase's checked styling for free.
    checked: InfoPanel.panelOpen && InfoPanel.currentIndex === timeTabIndex

    onClicked: {
        if (checked)
            InfoPanel.close();
        else
            InfoPanel.show(timeTabIndex);
    }

    Row {
        spacing: 8

        Loader {
            anchors.verticalCenter: parent.verticalCenter
            active: !root.plain
            visible: active
            height: root.height - 4
            sourceComponent: Skins.barClock === "flip-down" ? flip : led
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: Colors.md3.on_surface
            font.pixelSize: root.height * 0.5
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            lineHeight: 0.85
            lineHeightMode: Text.ProportionalHeight
        }
    }

    Component {
        id: flip

        FlipClock {
            implicitWidth: height * aspect
        }
    }

    Component {
        id: led

        LedClock {
            fill: 0.6
            tint: Settings.skins.barClockColor
        }
    }
}
