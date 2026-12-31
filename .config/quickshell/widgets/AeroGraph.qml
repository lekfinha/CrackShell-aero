import QtQuick

// The task manager's history graph: a black well, a grid that crawls left
// with the samples, a glowing line, and the glass over it.
Rectangle {
    id: root

    // Oldest first. Drawn against the right edge until the window fills.
    property var values: []
    // Optional second line, for the network's other direction.
    property var values2: []
    property real maximum: 100
    property int samples: 60
    property color line: "#35ff4a"
    property color line2: "#ffd23a"
    property color grid: "#0c5a2c"
    // Bumped by whoever owns the samples, so the grid moves with them.
    property int tick: 0

    color: "#020a04"
    radius: 3
    border.width: 1
    border.color: "#80000000"

    onValuesChanged: canvas.requestPaint()
    onMaximumChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        anchors.margins: 1
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        function plot(ctx, values, color) {
            if (values.length < 2)
                return;
            const step = width / (root.samples - 1);
            const x = i => width - (values.length - 1 - i) * step;
            const y = v => height - 1 - Math.max(0, Math.min(1, v / root.maximum)) * (height - 3);
            ctx.beginPath();
            values.forEach((v, i) => i ? ctx.lineTo(x(i), y(v)) : ctx.moveTo(x(i), y(v)));
            ctx.strokeStyle = Qt.rgba(color.r, color.g, color.b, 0.25);
            ctx.lineWidth = 4;
            ctx.stroke();
            ctx.strokeStyle = color;
            ctx.lineWidth = 1.3;
            ctx.stroke();
            ctx.lineTo(width, height);
            ctx.lineTo(x(0), height);
            ctx.closePath();
            const fill = ctx.createLinearGradient(0, 0, 0, height);
            fill.addColorStop(0, Qt.rgba(color.r, color.g, color.b, 0.45));
            fill.addColorStop(1, Qt.rgba(color.r, color.g, color.b, 0.04));
            ctx.fillStyle = fill;
            ctx.fill();
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const cell = 12;
            const shift = (root.tick * width / (root.samples - 1)) % cell;
            ctx.strokeStyle = root.grid;
            ctx.lineWidth = 1;
            ctx.beginPath();
            for (let gx = width - shift; gx > 0; gx -= cell) {
                ctx.moveTo(Math.round(gx) + 0.5, 0);
                ctx.lineTo(Math.round(gx) + 0.5, height);
            }
            for (let gy = height; gy > 0; gy -= cell) {
                ctx.moveTo(0, Math.round(gy) - 0.5);
                ctx.lineTo(width, Math.round(gy) - 0.5);
            }
            ctx.stroke();
            plot(ctx, root.values2, root.line2);
            plot(ctx, root.values, root.line);
        }
    }

    // The glass in front of the tube.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        anchors.bottomMargin: parent.height * 0.55
        topLeftRadius: 3
        topRightRadius: 3
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#30ffffff"
            }
            GradientStop {
                position: 1
                color: "#08ffffff"
            }
        }
    }
}
