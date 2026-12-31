import QtQuick

// A Rectangle that isn't flat: whatever `color` says, with the Aero sheen
// over it — a lit upper half with a hard lower edge, a bright line on top, a
// dark one below. Drop-in for a plain Rectangle on anything raised (buttons,
// cards, rows, pills). Paints nothing extra while the colour is transparent,
// so a row that only fills on hover still works.
Rectangle {
    id: root

    // How strong the sheen is. A whole card wants less than a button.
    property real shine: 1
    // Pressed in: the light moves to the bottom edge.
    property bool sunken: false

    Item {
        anchors.fill: parent
        visible: root.color.a > 0.02 && root.shine > 0
        opacity: Math.min(1, root.color.a * 1.5) * root.shine

        Rectangle {
            x: 1
            y: 1
            width: parent.width - 2
            // A sheen half a tall card high reads as a stain, so it stops.
            height: Math.min(parent.height / 2, 46)
            topLeftRadius: Math.max(0, root.topLeftRadius - 1)
            topRightRadius: Math.max(0, root.topRightRadius - 1)
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: root.sunken ? "#30000000" : "#38ffffff"
                }
                GradientStop {
                    position: 1
                    color: root.sunken ? "#08000000" : "#0effffff"
                }
            }
        }

        Rectangle {
            x: root.topLeftRadius / 2 + 1
            y: 1
            width: parent.width - x - root.topRightRadius / 2 - 1
            height: 1
            color: root.sunken ? "#50000000" : "#50ffffff"
        }

        Rectangle {
            x: root.bottomLeftRadius / 2 + 1
            y: parent.height - 2
            width: parent.width - x - root.bottomRightRadius / 2 - 1
            height: 1
            color: root.sunken ? "#30ffffff" : "#38000000"
        }
    }
}
