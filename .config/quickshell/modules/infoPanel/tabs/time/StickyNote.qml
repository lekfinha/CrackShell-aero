import QtQuick
import Quickshell

import qs.config
import qs.widgets

// A Windows 7 sticky note. The top strip is the pad: click it for the next
// colour, drag it to move the note even while writing.
Item {
    id: root

    // Which of `timeTab.notes` this is.
    required property int slot

    readonly property var pads: Skins.reminderPads
    readonly property string pad: {
        const saved = Settings.timeTab.notes?.[root.slot]?.pad;
        return root.pads.indexOf(saved) >= 0 ? saved : root.pads[root.slot % root.pads.length];
    }
    // While writing, a drag over the text selects it instead of moving the note.
    readonly property bool holdsPointer: edit.activeFocus && textHover.hovered

    function save(pad) {
        const all = [];
        for (let i = 0; i < Math.max(root.slot + 1, Settings.timeTab.notes?.length ?? 0); i++)
            all.push({
                text: Settings.timeTab.notes?.[i]?.text ?? "",
                pad: Settings.timeTab.notes?.[i]?.pad ?? ""
            });
        all[root.slot] = {
            text: edit.text,
            pad: pad
        };
        Settings.timeTab.notes = all;
    }

    PaperPad {
        anchors.fill: parent
        pad: root.pad
    }

    // Until it's being written on, the paper is there to be dragged: a TextEdit
    // would keep the press for itself.
    MouseArea {
        anchors.fill: view
        z: 1
        enabled: !edit.activeFocus
        visible: enabled
        cursorShape: Qt.IBeamCursor
        onClicked: event => {
            const at = mapToItem(edit, event.x, event.y);
            edit.forceActiveFocus();
            edit.cursorPosition = edit.positionAt(at.x, at.y);
        }
    }

    Rectangle {
        id: strip

        x: 4
        y: 3
        width: parent.width - 18
        height: 14
        color: stripHover.hovered ? "#24000000" : "#12000000"

        HoverHandler {
            id: stripHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: root.save(root.pads[(root.pads.indexOf(root.pad) + 1) % root.pads.length])
        }
    }

    Flickable {
        id: view

        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 20
        anchors.topMargin: strip.y + strip.height + 4
        anchors.bottomMargin: 26
        contentHeight: edit.height
        interactive: false
        clip: true

        HoverHandler {
            id: textHover
        }

        WheelHandler {
            onWheel: event => view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY - event.angleDelta.y / 3))
        }

        TextEdit {
            id: edit

            width: view.width
            height: Math.max(view.height, implicitHeight)
            color: Skins.padInk
            selectionColor: "#80b08020"
            selectedTextColor: Skins.padInk
            selectByMouse: true
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            font.family: "Segoe Print, Comic Neue, Noto Sans"
            font.pixelSize: 13

            Component.onCompleted: text = Settings.timeTab.notes?.[root.slot]?.text ?? ""
            // Every keystroke: ConfigLoader already gathers its writes.
            onTextChanged: if (text !== (Settings.timeTab.notes?.[root.slot]?.text ?? ""))
                root.save(root.pad)
            onCursorRectangleChanged: {
                if (cursorRectangle.y < view.contentY)
                    view.contentY = cursorRectangle.y;
                else if (cursorRectangle.y + cursorRectangle.height > view.contentY + view.height)
                    view.contentY = cursorRectangle.y + cursorRectangle.height - view.height;
            }
            Keys.onEscapePressed: focus = false

            Text {
                visible: edit.text === "" && !edit.activeFocus
                text: Strings.tr("time.note.empty")
                color: Skins.padInkSoft
                font: edit.font
            }
        }
    }
}
