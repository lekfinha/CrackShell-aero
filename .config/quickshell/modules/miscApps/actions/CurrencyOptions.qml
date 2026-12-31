pragma ComponentBehavior: Bound

import QtQuick
import qs.widgets
import qs.config
import qs.services

// CurrencyOptions
// ---------------
// Thin view over the Currency service: the conversion itself is a
// cross-rate off a cached table, so typing never costs a request. The
// only thing that can start one is opening this view (ensureFresh, which
// no-ops while the cache is young) or the refresh button.
//
// Both amounts are editable and whichever one you type in is the source.
// The feedback loop that would otherwise follow — writing the result into
// the other field, which re-converts, which writes back — is avoided by
// driving the conversion off onTextEdited, which fires only for a human
// edit and stays silent when we assign the text ourselves.
Column {
    id: root

    signal escapePressed

    property string fromCode: "USD"
    property string toCode: "CLP"

    readonly property var options: Currency.currencies.map(code => ({
                value: code,
                label: code
            }))

    width: 260
    spacing: 8

    // One amount and its currency. An inline component is its own type, so
    // everything it needs arrives as a property instead of reaching for the
    // ids in this file.
    component AmountRow: Row {
        id: amountRow

        property alias text: input.text
        // Which field the user is typing in, which is what picks the
        // direction of the conversion.
        property alias editing: input.activeFocus
        property var options: []
        property string code: ""

        signal edited(string value)
        signal codeSelected(string value)
        signal escaped

        function focusInput() {
            input.forceActiveFocus();
        }

        width: 260
        spacing: 8

        Rectangle {
            width: amountRow.width - 92 - 8
            height: 34
            radius: 8
            color: Colors.md3.surface_container_high
            border.color: input.activeFocus ? Colors.md3.primary : Colors.md3.outline_variant
            border.width: 1

            TextInput {
                id: input

                anchors.fill: parent
                anchors.margins: 10
                verticalAlignment: TextInput.AlignVCenter
                color: Colors.md3.on_surface
                font.pixelSize: 12
                clip: true
                selectByMouse: true
                validator: RegularExpressionValidator {
                    regularExpression: /[0-9]*\.?[0-9]*/
                }

                onTextEdited: amountRow.edited(text)

                Keys.onEscapePressed: amountRow.escaped()
            }
        }

        Dropdown {
            width: 92
            options: amountRow.options
            value: amountRow.code
            onSelected: newValue => amountRow.codeSelected(newValue)
        }
    }

    // Opening the view is the trigger, not every keystroke — and even
    // this only fetches if the cached table has actually aged out.
    Component.onCompleted: {
        Currency.ensureFresh();
        fromRow.focusInput();
        root._recompute();
    }

    onFromCodeChanged: root._recompute()
    onToCodeChanged: root._recompute()

    // A fresh table has to reach the fields too: on a first open the rates
    // land a second after the view is built, so without this the converted
    // side would sit blank until the next keystroke.
    Connections {
        target: Currency

        function onRatesChanged() {
            root._recompute();
        }
    }

    function _format(value) {
        // NaN means the table has no rate for one of the pair — usually
        // "nothing fetched yet", which is a different thing from a
        // conversion that really is zero, so leave the field blank.
        return isNaN(value) ? "" : value.toFixed(2);
    }

    function _convert(text, from, to) {
        return root._format(Currency.convert(parseFloat(text) || 0, from, to));
    }

    // Recompute the field nobody is typing in. Used when the pair or the
    // rate table changes, where there is no edit to hang the direction off.
    function _recompute() {
        if (toRow.editing)
            fromRow.text = root._convert(toRow.text, root.toCode, root.fromCode);
        else
            toRow.text = root._convert(fromRow.text, root.fromCode, root.toCode);
    }

    // The swap still earns its keep with two editable fields: it carries
    // the numbers over as well as the codes, so "1 USD = 1013 CLP" becomes
    // "1013 CLP = 1 USD" rather than a re-conversion of whatever was there.
    function _swap() {
        const previousCode = root.fromCode;
        const previousFrom = fromRow.text;
        const previousTo = toRow.text;
        root.fromCode = root.toCode;
        root.toCode = previousCode;
        fromRow.text = previousTo;
        toRow.text = previousFrom;
    }

    AmountRow {
        id: fromRow

        options: root.options
        code: root.fromCode
        text: "1"
        onCodeSelected: newValue => root.fromCode = newValue
        onEdited: value => toRow.text = root._convert(value, root.fromCode, root.toCode)
        onEscaped: root.escapePressed()
    }

    AmountRow {
        id: toRow

        options: root.options
        code: root.toCode
        onCodeSelected: newValue => root.toCode = newValue
        onEdited: value => fromRow.text = root._convert(value, root.toCode, root.fromCode)
        onEscaped: root.escapePressed()
    }

    Row {
        spacing: 8

        Gloss {
            width: root.width - 34 - 8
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

        Gloss {
            id: refreshButton
            width: 34
            height: 30
            radius: 15
            color: refreshArea.containsMouse ? Colors.md3.surface_container_high : Colors.md3.surface_container

            Icon {
                anchors.centerIn: parent
                name: "common/refresh"
                size: 14
            }

            MouseArea {
                id: refreshArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Currency.refresh()
            }

            Tooltip {
                target: refreshButton
                text: Strings.tr("currency.refresh")
            }
        }
    }

    Text {
        width: root.width
        wrapMode: Text.Wrap
        font.pixelSize: 11
        color: Colors.md3.on_surface_variant
        text: Currency.loading ? Strings.tr("currency.loading") : Currency.errorMessage.length > 0 ? Strings.tr("currency.failed") : Currency.fetchedAt > 0 ? Strings.tr("currency.asOf") + " " + Qt.formatDateTime(new Date(Currency.fetchedAt), "dd/MM HH:mm") : Strings.tr("currency.loading")
    }

}
