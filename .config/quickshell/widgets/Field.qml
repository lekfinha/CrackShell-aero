import QtQuick
import QtQuick.Layouts
import qs.config

// A labelled settings row: the label above, whatever it configures below.
// Lived as an inline component inside PreferencesPopup until the wallpaper
// tab grew its own settings popup and needed the same shape.
ColumnLayout {
    id: root

    property string label: ""

    Layout.fillWidth: true
    spacing: 4

    Text {
        text: root.label
        color: Colors.md3.on_surface_variant
        font.pixelSize: 12
    }
}
