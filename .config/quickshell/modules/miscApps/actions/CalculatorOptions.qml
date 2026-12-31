pragma ComponentBehavior: Bound

import QtQuick
import qs.widgets
import qs.config
import qs.services

// CalculatorOptions
// -----------------
// The tools calculator. All arithmetic goes through Calc (qalc), never
// through QML: a key only ever edits the expression string, and the
// engine is asked what it evaluates to.
//
// Calc.request() rather than Calc.evaluate(): the shared evaluate() slot
// belongs to the launcher, and this view also fires memory operations
// that must not clobber the live preview's own result.
//
// Two key pages instead of one wall of buttons — the basic pad is what
// gets used, the scientific keys are one tap away. DEG/RAD and the
// memory register live on the engine (Calc.degrees, Calc.memory) so the
// launcher and any future gadget skin agree with this view.
Column {
    id: root

    signal escapePressed

    property string expression: ""
    property string preview: ""
    property bool scientific: false

    // Dressed as the Glossy Calculator gadget: its display and its body behind
    // ours, and its colours on the keys — grey digits, blue operators, orange
    // equals. The gadget's own key bitmaps are 30x21 and blur at this size.
    readonly property bool gadget: Skins.gadgetTools
    readonly property real keyWidth: (root.width - (root.gadget ? 16 : 0) - 12) / 4
    readonly property color operatorColor: "#19a3ff"
    readonly property color equalsColor: "#ff9d1c"

    width: 260
    spacing: root.gadget ? 0 : 8

    // qalc prints a real minus sign (U+2212); feeding that back into a new
    // expression parses as garbage, so anything taken from the engine's
    // output comes back through here first.
    function _plain(text) {
        return text.replace(/−/g, "-");
    }

    function _append(text) {
        root.expression += text;
    }

    function _clear() {
        root.expression = "";
        root.preview = "";
    }

    function _backspace() {
        root.expression = root.expression.slice(0, -1);
    }

    function _equals() {
        if (root.expression.trim().length === 0)
            return;
        Calc.request(root.expression, result => {
            if (result.length === 0)
                return;
            // Chaining: the answer becomes the next expression, so
            // pressing "+ 2 =" after it keeps working.
            root.expression = root._plain(result);
            root.preview = "";
        });
    }

    // Memory arithmetic is also the engine's job — M+ is "<memory>+(<expr>)"
    // handed to qalc, not a parseFloat in QML.
    function _memoryOp(op) {
        if (op === "MC") {
            Calc.memory = "0";
            return;
        }
        if (op === "MR") {
            root._append(root._plain(Calc.memory));
            return;
        }
        const value = root.expression.trim().length > 0 ? root.expression : "0";
        const expr = op === "MS" ? value : Calc.memory + (op === "M+" ? "+(" : "-(") + value + ")";
        Calc.request(expr, result => {
            if (result.length > 0)
                Calc.memory = root._plain(result);
        });
    }

    // One qalc process per keystroke would be absurd, so the live preview
    // waits for a pause in typing. The debounce inside Calc only guards
    // its own shared slot, not request().
    onExpressionChanged: previewDebounce.restart()
    // onExpressionChanged doesn't fire for the value the property starts
    // with, so the preview would stay blank for a pre-filled expression.
    Component.onCompleted: previewDebounce.restart()

    Timer {
        id: previewDebounce
        interval: 250
        onTriggered: {
            if (root.expression.trim().length === 0) {
                root.preview = "";
                return;
            }
            Calc.request(root.expression, result => root.preview = result);
        }
    }

    // --- display -----------------------------------------------------------
    Rectangle {
        width: root.width
        height: 72
        radius: root.gadget ? 0 : 16
        color: root.gadget ? "transparent" : Colors.md3.surface_container

        Image {
            anchors.fill: parent
            visible: root.gadget
            source: Skins.assets + "gadgets/calc-display.png"
            smooth: true
        }

        TextInput {
            id: input
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            horizontalAlignment: TextInput.AlignRight
            color: root.gadget ? "#f4f8ff" : Colors.md3.on_surface
            font.pixelSize: 20
            clip: true
            selectByMouse: true
            focus: true

            // Two-way by hand rather than a binding: the key pad writes
            // `expression` and so does typing, and a plain binding in
            // either direction would be broken by the other one.
            text: root.expression
            onTextChanged: if (text !== root.expression)
                root.expression = text

            Keys.onReturnPressed: root._equals()
            Keys.onEnterPressed: root._equals()
            // Escape isn't guaranteed to bubble up through NavStack's
            // Loader once this has focus — same explicit forward as the
            // other views here.
            Keys.onEscapePressed: root.escapePressed()
        }

        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 10
            text: root.preview
            color: root.gadget ? root.operatorColor : Colors.md3.on_surface_variant
            font.pixelSize: 13
        }
    }

    Item {
        width: root.width
        height: body.height + body.y * 2

        Image {
            anchors.fill: parent
            visible: root.gadget
            source: Skins.assets + "gadgets/calc-body.png"
            smooth: true
        }

        Column {
            id: body
            y: root.gadget ? 8 : 0
            x: y
            spacing: root.gadget ? 6 : 8

            // --- mode chips --------------------------------------------------------
            Row {
                spacing: 4

                Chip {
                    label: root.scientific ? "123" : "f(x)"
                    active: root.scientific
                    onClicked: root.scientific = !root.scientific
                }

                Chip {
                    label: Calc.degrees ? "DEG" : "RAD"
                    active: Calc.degrees
                    onClicked: Calc.degrees = !Calc.degrees
                }

                Chip {
                    label: "M " + Calc.memory
                    active: Calc.memory !== "0"
                    onClicked: root._memoryOp("MR")
                }
            }

            Grid {
                columns: 4
                spacing: 4

                Repeater {
                    model: root.scientific ? root.scientificKeys : root.basicKeys

                    Key {
                        required property var modelData
                        label: modelData.label
                        onClicked: modelData.action ? modelData.action() : root._append(modelData.insert)
                    }
                }
            }

            Key {
                width: root.keyWidth * 4 + 12
                label: "="
                accent: true
                onClicked: root._equals()
            }
        }
    }

    // --- key pads ----------------------------------------------------------
    // Both pads are built from the same flat key list, four to a row:
    // { label, insert } appends, or { label, action } calls a function.
    readonly property var basicKeys: [
        {
            label: "C",
            action: () => root._clear()
        },
        {
            label: "⌫",
            action: () => root._backspace()
        },
        {
            label: "%",
            insert: "%"
        },
        {
            label: "÷",
            insert: "/"
        },
        {
            label: "7",
            insert: "7"
        },
        {
            label: "8",
            insert: "8"
        },
        {
            label: "9",
            insert: "9"
        },
        {
            label: "×",
            insert: "*"
        },
        {
            label: "4",
            insert: "4"
        },
        {
            label: "5",
            insert: "5"
        },
        {
            label: "6",
            insert: "6"
        },
        {
            label: "−",
            insert: "-"
        },
        {
            label: "1",
            insert: "1"
        },
        {
            label: "2",
            insert: "2"
        },
        {
            label: "3",
            insert: "3"
        },
        {
            label: "+",
            insert: "+"
        },
        {
            label: "(",
            insert: "("
        },
        {
            label: ")",
            insert: ")"
        },
        {
            label: "0",
            insert: "0"
        },
        {
            label: ".",
            insert: "."
        }
    ]

    readonly property var scientificKeys: [
        {
            label: "sin",
            insert: "sin("
        },
        {
            label: "cos",
            insert: "cos("
        },
        {
            label: "tan",
            insert: "tan("
        },
        {
            label: "π",
            insert: "pi"
        },
        {
            label: "asin",
            insert: "asin("
        },
        {
            label: "acos",
            insert: "acos("
        },
        {
            label: "atan",
            insert: "atan("
        },
        {
            label: "e",
            insert: "e"
        },
        {
            label: "x²",
            insert: "^2"
        },
        {
            label: "x³",
            insert: "^3"
        },
        {
            label: "xʸ",
            insert: "^"
        },
        {
            label: "√",
            insert: "sqrt("
        },
        {
            label: "∛",
            insert: "cbrt("
        },
        {
            label: "log",
            insert: "log10("
        },
        {
            label: "ln",
            insert: "ln("
        },
        {
            label: "n!",
            insert: "!"
        },
        {
            label: "MC",
            action: () => root._memoryOp("MC")
        },
        {
            label: "MR",
            action: () => root._memoryOp("MR")
        },
        {
            label: "M+",
            action: () => root._memoryOp("M+")
        },
        {
            label: "M−",
            action: () => root._memoryOp("M-")
        }
    ]

    // Local to this view: the pad's key style. Nothing outside the
    // calculator needs a 4-up square key, so it stays here rather than in
    // widgets/.
    component Key: Item {
        id: key

        property string label: ""
        property bool accent: false
        signal clicked

        readonly property bool hovered: mouseArea.containsMouse

        implicitWidth: root.keyWidth
        implicitHeight: 38

        Rectangle {
            anchors.fill: parent
            visible: !root.gadget
            radius: 12
            color: key.accent ? (key.hovered ? Colors.md3.primary : Colors.md3.primary_container) : (key.hovered ? Colors.md3.surface_container_high : Colors.md3.surface_container)

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }

        // The gadget's keys have no box: a glow while they're touched and
        // the light catching the edge underneath.
        Rectangle {
            anchors.fill: parent
            visible: root.gadget
            radius: 4
            color: Qt.rgba(1, 1, 1, mouseArea.pressed ? 0.2 : key.hovered ? 0.09 : 0)
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.gadget
            width: parent.width * 0.8
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0
                    color: "transparent"
                }
                GradientStop {
                    position: 0.5
                    color: "#70ffffff"
                }
                GradientStop {
                    position: 1
                    color: "transparent"
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: key.label
            color: root.gadget ? (key.accent ? root.equalsColor : /^[0-9.]$/.test(key.label) ? "#d0d0d0" : root.operatorColor) : key.accent ? Colors.md3.on_primary_container : Colors.md3.on_surface
            font.pixelSize: root.gadget ? 17 : 14
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: key.clicked()
        }
    }

    component Chip: Item {
        id: chip

        property string label: ""
        property bool active: false
        signal clicked

        readonly property bool hovered: mouseArea.containsMouse

        implicitWidth: Math.max(48, chipText.implicitWidth + 20)
        implicitHeight: 26

        Gloss {
            anchors.fill: parent
            radius: 13
            color: root.gadget ? Qt.rgba(1, 1, 1, chip.hovered ? 0.18 : 0.08) : chip.active ? Colors.md3.primary_container : (chip.hovered ? Colors.md3.surface_container_high : Colors.md3.surface_container)

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }

        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: root.gadget ? (chip.active ? root.operatorColor : "#b8b8b8") : chip.active ? Colors.md3.on_primary_container : Colors.md3.on_surface_variant
            font.pixelSize: 11
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }
}
