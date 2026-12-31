pragma ComponentBehavior: Bound

import QtQuick
import qs.widgets
import qs.config
import qs.services

// UnitConverterOptions
// --------------------
// A view over Calc.request(), not a table of conversion factors: qalc
// already knows every unit here and how they relate, so a conversion is
// just the string "<value> <from> to <to>" handed to the engine. That is
// also why temperatures work at all — °C to °F is an offset, not a
// factor, and nothing here has to know that.
//
// Unit labels are symbols rather than words on purpose: "ft", "kg" and
// "°C" read the same in both languages, so only the category names need
// translating.
Column {
    id: root

    signal escapePressed

    // `unit` is what qalc is told; `label` is what the user sees.
    readonly property var categories: [
        {
            value: "length",
            label: Strings.tr("units.length"),
            units: [
                {
                    value: "mm",
                    label: "mm"
                },
                {
                    value: "cm",
                    label: "cm"
                },
                {
                    value: "m",
                    label: "m"
                },
                {
                    value: "km",
                    label: "km"
                },
                {
                    value: "in",
                    label: "in"
                },
                {
                    value: "ft",
                    label: "ft"
                },
                {
                    value: "yd",
                    label: "yd"
                },
                {
                    value: "mi",
                    label: "mi"
                }
            ]
        },
        {
            value: "mass",
            label: Strings.tr("units.mass"),
            units: [
                {
                    value: "g",
                    label: "g"
                },
                {
                    value: "kg",
                    label: "kg"
                },
                {
                    value: "t",
                    label: "t"
                },
                {
                    value: "oz",
                    label: "oz"
                },
                {
                    value: "lb",
                    label: "lb"
                },
                {
                    value: "st",
                    label: "st"
                }
            ]
        },
        {
            // qalc parses "degC" as degrees·coulomb·volt nonsense, so the
            // temperature units have to be spelled out as words.
            value: "temperature",
            label: Strings.tr("units.temperature"),
            units: [
                {
                    value: "celsius",
                    label: "°C"
                },
                {
                    value: "fahrenheit",
                    label: "°F"
                },
                {
                    value: "kelvin",
                    label: "K"
                }
            ]
        }
    ]

    property string category: "length"
    property string fromUnit: "ft"
    property string toUnit: "m"
    property string amount: "1"
    property string result: ""

    readonly property var currentCategory: root.categories.find(c => c.value === root.category)
    readonly property var units: root.currentCategory ? root.currentCategory.units : []

    width: 260
    spacing: 8

    function _selectCategory(value) {
        root.category = value;
        // The old units belong to the old category — reset to that
        // category's first pair rather than asking qalc for "1 ft to kg".
        const units = root.categories.find(c => c.value === value).units;
        root.fromUnit = units[0].value;
        root.toUnit = units[units.length > 1 ? 1 : 0].value;
    }

    function _swap() {
        const previous = root.fromUnit;
        root.fromUnit = root.toUnit;
        root.toUnit = previous;
    }

    // One qalc process per keystroke is what the debounce is for; the
    // whole conversion is re-run whenever any of the three inputs change.
    onAmountChanged: convertDebounce.restart()
    onFromUnitChanged: convertDebounce.restart()
    onToUnitChanged: convertDebounce.restart()
    Component.onCompleted: convertDebounce.restart()

    Timer {
        id: convertDebounce
        interval: 250
        onTriggered: {
            const amount = root.amount.trim();
            if (amount.length === 0) {
                root.result = "";
                return;
            }
            Calc.request(amount + " " + root.fromUnit + " to " + root.toUnit, output => root.result = output);
        }
    }

    Dropdown {
        width: root.width
        options: root.categories.map(c => ({
                    value: c.value,
                    label: c.label
                }))
        value: root.category
        onSelected: newValue => root._selectCategory(newValue)
    }

    // --- from --------------------------------------------------------------
    Row {
        spacing: 8

        Rectangle {
            width: root.width - 92 - 8
            height: 34
            radius: 8
            color: Colors.md3.surface_container_high
            border.color: Colors.md3.outline_variant
            border.width: 1

            TextInput {
                id: amountInput
                anchors.fill: parent
                anchors.margins: 10
                verticalAlignment: TextInput.AlignVCenter
                color: Colors.md3.on_surface
                font.pixelSize: 12
                clip: true
                focus: true
                selectByMouse: true
                // Decimal point, not comma: Calc passes `decimal comma off`
                // to qalc, so a dot is what the engine will understand.
                validator: RegularExpressionValidator {
                    regularExpression: /-?[0-9]*\.?[0-9]*/
                }

                text: root.amount
                onTextChanged: if (text !== root.amount)
                    root.amount = text

                Keys.onEscapePressed: root.escapePressed()
            }
        }

        Dropdown {
            width: 92
            options: root.units
            value: root.fromUnit
            onSelected: newValue => root.fromUnit = newValue
        }
    }

    // --- to ------------------------------------------------------------------
    Row {
        spacing: 8

        Rectangle {
            width: root.width - 92 - 8
            height: 34
            radius: 8
            color: Colors.md3.surface_container

            Text {
                anchors.fill: parent
                anchors.margins: 10
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: root.result
                color: Colors.md3.on_surface
                font.pixelSize: 13
            }
        }

        Dropdown {
            width: 92
            options: root.units
            value: root.toUnit
            onSelected: newValue => root.toUnit = newValue
        }
    }

    Gloss {
        width: root.width
        height: 30
        radius: 15
        color: swapArea.containsMouse ? Colors.md3.surface_container_high : Colors.md3.surface_container

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        Text {
            anchors.centerIn: parent
            text: "⇅ " + Strings.tr("units.swap")
            color: Colors.md3.on_surface
            font.pixelSize: 12
        }

        MouseArea {
            id: swapArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root._swap()
        }
    }
}
