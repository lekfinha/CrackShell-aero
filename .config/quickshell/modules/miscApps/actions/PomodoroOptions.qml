pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.widgets
import qs.config
import qs.services

// PomodoroOptions
// ---------------
// Thin view over the Pomodoro service: the clock and the state machine
// live there precisely so closing this popup doesn't stop the timer, so
// nothing here holds state of its own — every number below is a binding
// on the service, and every button is one call into it.
Column {
    id: root

    signal escapePressed

    width: 260
    spacing: 10

    // Same − value + shape as PreferencesPopup's steppers, kept local for
    // the same reason theirs are: nothing outside wants this exact style.
    component Nudge: Gloss {
        property string glyph: ""
        signal clicked

        implicitWidth: 26
        implicitHeight: 26
        radius: 6
        color: nudgeArea.containsMouse ? Colors.md3.surface_container_highest : Colors.md3.surface_container_high

        Text {
            anchors.centerIn: parent
            text: parent.glyph
            color: Colors.md3.on_surface
            font.pixelSize: 14
        }

        MouseArea {
            id: nudgeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    component Stepper: RowLayout {
        id: stepper

        property string label: ""
        property int value: 0
        property int minimum: 1
        property int maximum: 180
        property string suffix: ""

        signal changed(int value)

        width: 260
        spacing: 6

        Text {
            Layout.fillWidth: true
            text: stepper.label
            color: Colors.md3.on_surface_variant
            font.pixelSize: 11
            elide: Text.ElideRight
        }

        Nudge {
            glyph: "−"
            onClicked: stepper.changed(Math.max(stepper.minimum, stepper.value - 1))
        }

        Text {
            Layout.preferredWidth: 42
            text: stepper.value + stepper.suffix
            color: Colors.md3.on_surface
            font.pixelSize: 13
            horizontalAlignment: Text.AlignHCenter
        }

        Nudge {
            glyph: "+"
            onClicked: stepper.changed(Math.min(stepper.maximum, stepper.value + 1))
        }
    }

    // Escape has to come from somewhere focusable, and this view has no
    // text field to carry it like the calculator and converters do.
    focus: true
    Keys.onEscapePressed: root.escapePressed()

    // --- current phase -------------------------------------------------
    Gloss {
        width: root.width
        height: 118
        radius: 16
        // A break is visually a different mode from focus, which is worth
        // more than consistency here: glancing at this should answer "am I
        // working or resting" before you read a single word.
        color: Pomodoro.phase === "work" ? Colors.md3.surface_container : Colors.md3.primary_container

        Behavior on color {
            ColorAnimation {
                duration: 200
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 2

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Strings.tr("pomodoro.phase." + Pomodoro.phase)
                color: Pomodoro.phase === "work" ? Colors.md3.on_surface_variant : Colors.md3.on_primary_container
                font.pixelSize: 12
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Pomodoro.remainingText
                color: Pomodoro.phase === "work" ? Colors.md3.on_surface : Colors.md3.on_primary_container
                font.pixelSize: 40
                // Proportional digits make a counting clock jitter on every
                // tick as the glyph widths change under it.
                font.family: "monospace"
                opacity: Pomodoro.paused ? 0.5 : 1.0
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Strings.tr("pomodoro.block") + " " + Pomodoro.block + " " + Strings.tr("pomodoro.of") + " " + Pomodoro.blocks
                color: Pomodoro.phase === "work" ? Colors.md3.on_surface_variant : Colors.md3.on_primary_container
                font.pixelSize: 11
            }
        }
    }

    // --- progress ------------------------------------------------------
    Gloss {
        width: root.width
        height: 6
        radius: 3
        color: Colors.md3.surface_container_highest

        Gloss {
            width: parent.width * Pomodoro.progress
            height: parent.height
            radius: parent.radius
            color: Colors.md3.primary
        }
    }

    // --- transport -----------------------------------------------------
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10

        PanelIconButton {
            id: playButton
            iconName: Pomodoro.running ? "media/pause" : "media/play"
            iconSize: 22
            backgroundColor: Colors.md3.surface_container_high
            onClicked: Pomodoro.toggle()

            Tooltip {
                target: playButton
                text: Pomodoro.running ? Strings.tr("pomodoro.pause") : Strings.tr("pomodoro.start")
            }
        }

        PanelIconButton {
            id: skipButton
            iconName: "media/next"
            backgroundColor: Colors.md3.surface_container_high
            onClicked: Pomodoro.skip()

            Tooltip {
                target: skipButton
                text: Strings.tr("pomodoro.skip")
            }
        }

        PanelIconButton {
            id: resetButton
            iconName: "common/refresh"
            backgroundColor: Colors.md3.surface_container_high
            onClicked: Pomodoro.reset()

            Tooltip {
                target: resetButton
                text: Strings.tr("pomodoro.reset")
            }
        }
    }

    // --- durations -----------------------------------------------------
    Text {
        text: Strings.tr("pomodoro.durations")
        color: Colors.md3.on_surface_variant
        font.pixelSize: 11
    }

    Stepper {
        label: Strings.tr("pomodoro.work")
        value: Settings.pomodoro.workMinutes
        suffix: " min"
        onChanged: v => Settings.pomodoro.workMinutes = v
    }

    Stepper {
        label: Strings.tr("pomodoro.shortBreak")
        value: Settings.pomodoro.shortBreakMinutes
        suffix: " min"
        onChanged: v => Settings.pomodoro.shortBreakMinutes = v
    }

    Stepper {
        label: Strings.tr("pomodoro.longBreak")
        value: Settings.pomodoro.longBreakMinutes
        suffix: " min"
        onChanged: v => Settings.pomodoro.longBreakMinutes = v
    }

    Stepper {
        label: Strings.tr("pomodoro.blocks")
        value: Settings.pomodoro.blocks
        maximum: 12
        onChanged: v => Settings.pomodoro.blocks = v
    }

    // --- alarm ---------------------------------------------------------
    Text {
        text: Strings.tr("pomodoro.sound")
        color: Colors.md3.on_surface_variant
        font.pixelSize: 11
    }

    Dropdown {
        width: root.width
        options: [["", "none"], ["freedesktop/stereo/alarm-clock-elapsed.oga", "clock"], ["ocean/stereo/alarm-clock-elapsed.oga", "ocean"], ["oxygen/stereo/phone-incoming-call.ogg", "phone"], ["oxygen/stereo/complete-media-burn.ogg", "done"], ["freedesktop/stereo/bell.oga", "bell"]].map(s => ({
                    value: s[0],
                    label: Strings.tr("pomodoro.sound." + s[1])
                }))
        value: Settings.pomodoro.sound
        onSelected: newValue => {
            Settings.pomodoro.sound = newValue;
            Pomodoro.ring();
        }
    }
}
