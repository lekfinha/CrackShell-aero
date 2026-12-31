import QtQuick

// The clock face drawn in code, for when the art pack isn't installed.
Item {
    id: root

    required property date now

    component Hand: Item {
        property real length: 0.3
        property real thick: 0.03
        property alias color: bar.color

        anchors.fill: parent

        Rectangle {
            id: bar

            x: (parent.width - width) / 2
            y: parent.height / 2 - height * 0.85
            width: Math.max(1.5, parent.width * parent.thick)
            height: parent.height * parent.length
            radius: width / 2
            antialiasing: true
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.width * 0.03
        radius: width / 2
        antialiasing: true
        border.width: Math.max(2, root.width * 0.035)
        border.color: "#9fb4c8"
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#ffffff"
            }
            GradientStop {
                position: 1
                color: "#d3deea"
            }
        }
    }

    Repeater {
        model: 12

        Item {
            required property int index

            anchors.fill: parent
            rotation: index * 30

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.height * 0.085
                width: root.width * (parent.index % 3 ? 0.014 : 0.026)
                height: root.height * (parent.index % 3 ? 0.05 : 0.08)
                antialiasing: true
                color: "#2c3e50"
            }
        }
    }

    Hand {
        length: 0.3
        thick: 0.045
        color: "#22303d"
        rotation: (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30
    }

    Hand {
        length: 0.42
        thick: 0.032
        color: "#22303d"
        rotation: (root.now.getMinutes() + root.now.getSeconds() / 60) * 6
    }

    Hand {
        length: 0.46
        thick: 0.012
        color: "#c0392b"
        rotation: root.now.getSeconds() * 6
    }

    // The glass: a highlight over the upper half.
    Rectangle {
        x: root.width * 0.14
        y: root.height * 0.07
        width: root.width * 0.72
        height: root.height * 0.42
        radius: height
        antialiasing: true
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#90ffffff"
            }
            GradientStop {
                position: 1
                color: "#08ffffff"
            }
        }
    }
}
