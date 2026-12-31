pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell

import qs.config
import qs.widgets
import qs.services
import "../../services/tablet.js" as Map

// Which piece of the tablet goes to which piece of the screen, by dragging
// two rectangles over a drawing of each. services/Tablet.qml does the rest.
AeroWindow {
    id: root

    title: Strings.tr("tablet.title")
    iconName: "common/gestures"
    implicitWidth: 780
    implicitHeight: body.implicitHeight + 33 + 9 + 36

    // The mapping as drawn, which runs ahead of the real one while dragging.
    property var region: Tablet.map.region
    property var area: Tablet.map.area
    property bool lockRatio: true

    readonly property var screenBox: Tablet.screenFor(Tablet.map.output)
    readonly property var areaMm: Map.mm(area, Tablet.model)

    Component.onCompleted: Tablet.refresh()

    Connections {
        target: Tablet
        function onMapChanged() {
            root.region = Tablet.map.region;
            root.area = Tablet.map.area;
        }
    }

    // Plugging it in with the window open should be enough.
    Timer {
        interval: 2500
        running: true
        repeat: true
        onTriggered: Tablet.refresh()
    }

    function useArea(scale) {
        Tablet.set({
            region: Map.full(),
            area: scale > 0 ? Map.matching(Tablet.model, root.screenBox, Map.full(), scale) : Map.full()
        });
    }

    // w/h in fractions of `on` that keeps the same shape as `other` has.
    function ratioFor(other, otherSize, on) {
        return root.lockRatio ? (other.w * otherSize.width) / (other.h * otherSize.height) / (on.width / on.height) : 0;
    }

    component Heading: Text {
        color: Colors.md3.primary
        font.pixelSize: 13
        font.bold: true
    }

    component Number: RowLayout {
        id: number

        property string label
        property real value
        property real maximum
        signal edited(real value)

        spacing: 6

        Text {
            Layout.preferredWidth: 38
            text: number.label
            color: Colors.md3.on_surface_variant
            font.pixelSize: 11
        }

        TextField {
            id: input
            Layout.fillWidth: true
            implicitHeight: 24
            text: String(number.value)
            color: Colors.md3.on_surface
            font.pixelSize: 12
            selectByMouse: true
            onEditingFinished: {
                const v = parseFloat(text.replace(",", "."));
                if (v >= 0 && v !== number.value)
                    number.edited(Math.min(number.maximum, v));
                text = Qt.binding(() => String(number.value));
            }
            background: Rectangle {
                radius: 3
                color: Colors.md3.surface_container_lowest
                border.width: 1
                border.color: input.activeFocus ? Colors.md3.primary : Colors.md3.outline_variant
            }
        }
    }

    // One of the area's four numbers, typed instead of dragged.
    function type(key, millimetres) {
        const next = Object.assign({}, root.area);
        const size = key === "x" || key === "w" ? Tablet.model.width : Tablet.model.height;
        next[key] = millimetres / size;
        next.w = Math.max(0.02, Math.min(1, next.w));
        next.h = Math.max(0.02, Math.min(1, next.h));
        next.x = Math.min(next.x, 1 - next.w);
        next.y = Math.min(next.y, 1 - next.h);
        Tablet.set({
            area: next
        });
    }

    RowLayout {
        id: body
        x: 18
        y: 18
        width: parent.width - 36
        spacing: 20

        // --- the two boards ----------------------------------------------
        ColumnLayout {
            Layout.preferredWidth: 420
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 8

            RowLayout {
                Heading {
                    Layout.fillWidth: true
                    text: Strings.tr("tablet.screen")
                }

                AeroCombo {
                    options: [
                        {
                            value: "",
                            label: Strings.tr("tablet.allScreens")
                        },
                        ...Quickshell.screens.map(s => ({
                                    value: s.name,
                                    label: s.name
                                }))]
                    current: Tablet.map.output
                    onSelected: v => Tablet.set({
                            output: v,
                            region: Map.full()
                        })
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: 210

                Rectangle {
                    id: screenBoard
                    anchors.centerIn: parent
                    readonly property real fit: Math.min(parent.width / root.screenBox.width, parent.height / root.screenBox.height)
                    width: root.screenBox.width * fit
                    height: root.screenBox.height * fit
                    color: "#101418"
                    border.width: 1
                    border.color: "black"

                    Repeater {
                        model: Quickshell.screens.filter(s => Tablet.map.output === "" || s.name === Tablet.map.output)

                        Image {
                            required property var modelData
                            x: (modelData.x - root.screenBox.x) * screenBoard.fit + 1
                            y: (modelData.y - root.screenBox.y) * screenBoard.fit + 1
                            width: modelData.width * screenBoard.fit - 2
                            height: modelData.height * screenBoard.fit - 2
                            sourceSize.width: 420
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            source: Colors.wallpaper ? "file://" + Colors.wallpaper : ""
                        }
                    }

                    AreaPicker {
                        rect: root.region
                        ratio: root.ratioFor(root.area, Tablet.model, root.screenBox)
                        text: Math.round(rect.w * root.screenBox.width) + " × " + Math.round(rect.h * root.screenBox.height) + " px"
                        onMoved: r => root.region = r
                        onDropped: Tablet.set({
                            region: root.region
                        })
                    }
                }
            }

            RowLayout {
                Layout.topMargin: 6

                Heading {
                    text: Strings.tr("tablet.tablet")
                }

                Text {
                    Layout.fillWidth: true
                    text: Tablet.model.name + (Tablet.device ? "" : " · " + Strings.tr("tablet.unplugged"))
                    color: Tablet.device ? Colors.md3.on_surface_variant : Colors.md3.error
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }

            // The body, with its buttons along the top like an Intuos.
            Item {
                Layout.fillWidth: true
                implicitHeight: 270

                Gloss {
                    id: tabletBody
                    anchors.centerIn: parent
                    readonly property real fit: Math.min((parent.width - 28) / Tablet.model.width, (parent.height - 52) / Tablet.model.height)
                    width: Tablet.model.width * fit + 28
                    height: Tablet.model.height * fit + 52
                    radius: 14
                    color: "#26282c"
                    border.width: 1
                    border.color: "#08090a"

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12
                        spacing: 6

                        Repeater {
                            model: Tablet.model.buttons.length

                            Gloss {
                                required property int index
                                width: 44
                                height: 14
                                radius: 7
                                color: Tablet.buttonAction(index) === "none" ? "#3a3d42" : Colors.md3.primary_container
                                border.width: 1
                                border.color: "#0c0d0e"

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.index + 1
                                    color: "#d0ffffff"
                                    font.pixelSize: 9
                                }
                            }
                        }
                    }

                    Rectangle {
                        x: 14
                        y: 38
                        width: parent.width - 28
                        height: parent.height - 52
                        radius: 3
                        color: "#1b1c1f"
                        border.width: 1
                        border.color: "#34373c"

                        AreaPicker {
                            rect: root.area
                            ratio: root.ratioFor(root.region, root.screenBox, Tablet.model)
                            text: root.areaMm.w + " × " + root.areaMm.h + " mm"
                            onMoved: r => root.area = r
                            onDropped: Tablet.set({
                                area: root.area
                            })
                        }
                    }
                }
            }
        }

        // --- the controls ------------------------------------------------
        ColumnLayout {
            Layout.preferredWidth: 280
            Layout.fillWidth: false
            Layout.alignment: Qt.AlignTop
            spacing: 8

            Heading {
                text: Strings.tr("tablet.oneClick")
            }

            Repeater {
                model: [["full", 0], ["drawing", 1], ["osu", 0.6]]

                AeroButton {
                    required property var modelData
                    Layout.fillWidth: true
                    text: Strings.tr("tablet.preset." + modelData[0])
                    onClicked: root.useArea(modelData[1])
                }
            }

            AeroCheck {
                Layout.fillWidth: true
                Layout.topMargin: 4
                text: Strings.tr("tablet.lockRatio")
                checked: root.lockRatio
                onToggled: on => root.lockRatio = on
            }

            AeroCheck {
                Layout.fillWidth: true
                text: Strings.tr("tablet.leftHanded")
                checked: Tablet.map.leftHanded
                onToggled: on => Tablet.set({
                        leftHanded: on
                    })
            }

            AeroCheck {
                Layout.fillWidth: true
                text: Strings.tr("tablet.relative")
                checked: Tablet.map.relative
                onToggled: on => Tablet.set({
                        relative: on
                    })
            }

            Heading {
                Layout.topMargin: 6
                text: Strings.tr("tablet.area")
            }

            GridLayout {
                columns: 2
                columnSpacing: 12
                rowSpacing: 6

                Repeater {
                    model: ["w", "h", "x", "y"]

                    Number {
                        required property string modelData
                        Layout.fillWidth: true
                        label: Strings.tr("tablet." + modelData)
                        value: root.areaMm[modelData]
                        maximum: modelData === "w" || modelData === "x" ? Tablet.model.width : Tablet.model.height
                        onEdited: v => root.type(modelData, v)
                    }
                }
            }

            Heading {
                Layout.topMargin: 6
                visible: Tablet.model.buttons.length > 0
                text: Strings.tr("tablet.buttons")
            }

            GridLayout {
                columns: 2
                columnSpacing: 8
                rowSpacing: 6

                Repeater {
                    model: Tablet.model.buttons.length

                    AeroCombo {
                        required property int index
                        Layout.fillWidth: true
                        implicitWidth: 100
                        options: Object.keys(Tablet.actions).map(id => ({
                                    value: id,
                                    label: (index + 1) + " · " + Strings.tr("tablet.key." + id)
                                }))
                        current: Tablet.buttonAction(index)
                        onSelected: v => Tablet.setButton(index, v)
                    }
                }
            }

            Heading {
                Layout.topMargin: 6
                text: Strings.tr("tablet.profiles")
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: Array.from(Settings.tablet.profiles)

                    AeroButton {
                        required property var modelData
                        text: modelData.name
                        onClicked: {
                            profileName.text = modelData.name;
                            Tablet.useProfile(modelData);
                        }
                    }
                }
            }

            RowLayout {
                spacing: 6

                TextField {
                    id: profileName
                    readonly property bool known: Array.from(Settings.tablet.profiles).some(p => p.name === text.trim())
                    Layout.fillWidth: true
                    implicitHeight: 26
                    placeholderText: Strings.tr("tablet.profileName")
                    placeholderTextColor: Colors.md3.outline
                    color: Colors.md3.on_surface
                    font.pixelSize: 12
                    background: Rectangle {
                        radius: 3
                        color: Colors.md3.surface_container_lowest
                        border.width: 1
                        border.color: profileName.activeFocus ? Colors.md3.primary : Colors.md3.outline_variant
                    }
                }

                AeroButton {
                    enabled: profileName.text.trim().length > 0
                    text: Strings.tr("tablet.save")
                    onClicked: Tablet.saveProfile(profileName.text.trim())
                }

                AeroButton {
                    enabled: profileName.known
                    iconName: "common/trash"
                    onClicked: Tablet.removeProfile(profileName.text.trim())
                }
            }
        }
    }
}
