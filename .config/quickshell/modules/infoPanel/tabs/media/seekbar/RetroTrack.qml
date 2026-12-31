import QtQuick
import qs.config
import qs.services
import qs.modules.infoPanel

// Seek bars from the players people had open in the 2000s. All of them are
// the same three pieces — a groove, what's been played, and a head — so this
// is one component and a table, like NyanTrack. Drawn rather than cut out of
// screenshots: they were flat gradients a few pixels tall to begin with, and
// drawn ones stay sharp at any width.
//
// The colours in the table are the ones they really had. With a cover to
// read and media.seekbarTint on, each is moved to the cover's hue keeping how
// light it was, so the shading that makes it look like itself stays: a
// YouTube bar for a blue album is that bar, in blue.
Item {
    id: root

    // 0..1.
    property real progress: 0
    property bool playing: false
    property bool dragging: false
    property string variant: "aero"

    readonly property var accent: {
        const hex = Settings.media.seekbarTint ? MediaColors.cover?.source_color ?? "" : "";
        if (!hex)
            return null;
        const c = Qt.color(hex);
        // 4285f4 is what matugen answers when an image has no colour at all.
        const grey = c.hslHue < 0 || c.hslSaturation < 0.1 || hex.toLowerCase().endsWith("4285f4");
        return {
            hue: Math.max(0, c.hslHue),
            fill: grey ? 0 : Math.max(0.55, Math.min(0.95, c.hslSaturation)),
            rest: grey ? 0 : 0.22
        };
    }

    // `rest` is for what was grey: a breath of the colour, not a coat.
    function tint(color, rest) {
        const c = Qt.color(color);
        return root.accent ? Qt.hsla(root.accent.hue, rest ? root.accent.rest : root.accent.fill, c.hslLightness, c.a) : c;
    }

    // `gloss` is a pane of light over the top half, `chunks` breaks the fill
    // into blocks, `sheen` runs a glint along it while the music plays.
    // groove/fill/head are [top, bottom] gradients. head.shape: "plate" is a
    // rectangle, "diamond" the iTunes marker, "triangle" the QuickTime one.
    readonly property var variants: ({
            // Windows 7 and Vista's progress bar.
            "aero": {
                height: 14,
                radius: 3,
                groove: ["#f6f6f6", "#c6c6c6"],
                border: "#8e8f8f",
                fill: ["#7fe08a", "#06b025"],
                gloss: true,
                sheen: true,
                head: {
                    shape: "plate",
                    width: 10,
                    height: 20,
                    radius: 3,
                    colors: ["#ffffff", "#c9c9c9"],
                    border: "#707070",
                    mark: "#a0a0a0"
                }
            },
            // Windows XP's, in blocks.
            "luna": {
                height: 14,
                radius: 3,
                groove: ["#d4d4d4", "#ffffff"],
                border: "#686868",
                fill: ["#a6ec9a", "#2dc02a"],
                chunks: true,
                head: {
                    shape: "plate",
                    width: 10,
                    height: 20,
                    radius: 2,
                    colors: ["#ffffff", "#d6d2c4"],
                    border: "#1c5180",
                    mark: "#8fae8a"
                }
            },
            // Mac OS X when it was meant to look lickable.
            "aqua": {
                height: 12,
                radius: 6,
                groove: ["#bdbdbd", "#f4f4f4"],
                border: "#8a8a8a",
                fill: ["#5aa4f2", "#7cc4ff"],
                gloss: true,
                head: {
                    shape: "plate",
                    width: 17,
                    height: 17,
                    radius: 8.5,
                    colors: ["#e8f3ff", "#5aa9f5"],
                    border: "#2b5f9e",
                    mark: "",
                    lit: true
                }
            },
            // YouTube again, once it went dark in 2010.
            "youtube10": {
                height: 7,
                radius: 0,
                groove: ["#5a5a5a", "#303030"],
                border: "#1c1c1c",
                fill: ["#e62d27", "#a01010"],
                head: {
                    shape: "plate",
                    width: 15,
                    height: 15,
                    radius: 7.5,
                    colors: ["#fafafa", "#b8b8b8"],
                    border: "#6a6a6a",
                    mark: ""
                }
            },
            // The grey Flash player, 2006.
            "youtube": {
                height: 9,
                radius: 0,
                groove: ["#b9b9b9", "#e6e6e6"],
                border: "#7d7d7d",
                fill: ["#e8443a", "#b00000"],
                head: {
                    shape: "plate",
                    width: 13,
                    height: 15,
                    radius: 3,
                    colors: ["#ffffff", "#b4b4b4"],
                    border: "#6a6a6a",
                    mark: "#8a8a8a"
                }
            },
            // Media Player 11: black glass with a lit blue tube.
            "wmp": {
                height: 7,
                radius: 3.5,
                groove: ["#05080f", "#2a3648"],
                border: "#4d5e78",
                fill: ["#b5ecff", "#1467d8"],
                head: {
                    shape: "plate",
                    width: 14,
                    height: 14,
                    radius: 7,
                    colors: ["#ffffff", "#7fa9d6"],
                    border: "#1c3557",
                    mark: ""
                }
            },
            // Winamp 2's base skin. It never filled in what was played: the
            // head was the whole story.
            "winamp": {
                height: 10,
                radius: 0,
                groove: ["#0f0f1a", "#25253c"],
                border: "#4a4a68",
                fill: null,
                head: {
                    shape: "plate",
                    width: 29,
                    height: 10,
                    radius: 0,
                    colors: ["#e6d9a8", "#8a7a48"],
                    border: "#2d2712",
                    mark: "#5c4f28"
                }
            },
            // The iTunes display: ink on pale green.
            "itunes": {
                height: 9,
                radius: 0,
                groove: ["#d9dfc4", "#eef1de"],
                border: "#3c4034",
                fill: ["#777c69", "#777c69"],
                head: {
                    shape: "diamond",
                    width: 9,
                    height: 9,
                    colors: ["#1e211a", "#1e211a"],
                    border: "#1e211a"
                }
            },
            // QuickTime Player's brushed metal.
            "quicktime": {
                height: 6,
                radius: 3,
                groove: ["#6f6f6f", "#c9c9c9"],
                border: "#4f4f4f",
                fill: ["#3f3f3f", "#7a7a7a"],
                head: {
                    shape: "triangle",
                    width: 13,
                    height: 11,
                    colors: ["#fafafa", "#fafafa"],
                    border: "#333333"
                }
            }
        })

    readonly property var art: root.variants[root.variant] ?? root.variants["aero"]

    // Seekbar keeps the head this far from either end so it never hangs off.
    readonly property real inset: root.art.head.width / 2
    readonly property real headX: root.inset + root.progress * Math.max(0, root.width - root.inset * 2)

    implicitHeight: 20

    Rectangle {
        id: groove

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.art.height
        radius: root.art.radius
        border.width: 1
        border.color: root.tint(root.art.border, true)
        gradient: Gradient {
            GradientStop {
                position: 0
                color: root.tint(root.art.groove[0], true)
            }
            GradientStop {
                position: 1
                color: root.tint(root.art.groove[1], true)
            }
        }

        Rectangle {
            id: fill

            visible: root.art.fill !== null && !root.art.chunks
            x: 1
            y: 1
            width: Math.max(0, root.headX - 1)
            height: parent.height - 2
            radius: Math.max(0, root.art.radius - 1)
            clip: true
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: root.tint(root.art.fill?.[0] ?? "transparent", false)
                }
                GradientStop {
                    position: 1
                    color: root.tint(root.art.fill?.[1] ?? "transparent", false)
                }
            }

            Rectangle {
                id: glint

                visible: root.art.sheen === true && root.playing
                width: 60
                height: parent.height
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: "#00ffffff"
                    }
                    GradientStop {
                        position: 0.5
                        color: "#90ffffff"
                    }
                    GradientStop {
                        position: 1
                        color: "#00ffffff"
                    }
                }

                SequentialAnimation on x {
                    running: glint.visible && InfoPanel.panelOpen
                    loops: Animation.Infinite
                    NumberAnimation {
                        from: -60
                        to: root.width
                        duration: 1600
                    }
                    PauseAnimation {
                        duration: 1400
                    }
                }
            }
        }

        Item {
            visible: root.art.chunks === true
            x: 2
            y: 2
            width: Math.max(0, root.headX - 2)
            height: parent.height - 4
            clip: true

            Row {
                height: parent.height
                spacing: 2

                Repeater {
                    model: root.art.chunks ? Math.ceil(root.width / 10) : 0

                    Rectangle {
                        width: 8
                        height: parent.height
                        gradient: Gradient {
                            GradientStop {
                                position: 0
                                color: root.tint(root.art.fill[0], false)
                            }
                            GradientStop {
                                position: 0.5
                                color: root.tint(root.art.fill[1], false)
                            }
                            GradientStop {
                                position: 1
                                color: root.tint(root.art.fill[0], false)
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: root.art.gloss === true
            x: 1
            y: 1
            width: parent.width - 2
            height: (parent.height - 2) * 0.48
            radius: Math.max(0, root.art.radius - 1)
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#c0ffffff"
                }
                GradientStop {
                    position: 1
                    color: "#40ffffff"
                }
            }
        }
    }

    Rectangle {
        visible: root.art.head.shape === "plate"
        x: root.headX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: root.art.head.width
        height: root.art.head.height
        radius: root.art.head.radius ?? 0
        border.width: 1
        border.color: root.tint(root.art.head.border, !root.art.head.lit)
        gradient: Gradient {
            GradientStop {
                position: 0
                color: root.tint(root.art.head.colors[0], !root.art.head.lit)
            }
            GradientStop {
                position: 1
                color: root.tint(root.art.head.colors[1], !root.art.head.lit)
            }
        }

        // The grip line down the middle.
        Rectangle {
            visible: (root.art.head.mark ?? "").length > 0
            anchors.centerIn: parent
            width: 1
            height: parent.height - 6
            color: root.tint(root.art.head.mark || "transparent", true)
        }
    }

    Rectangle {
        visible: root.art.head.shape === "diamond"
        x: root.headX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: root.art.head.width * Math.SQRT1_2
        height: width
        rotation: 45
        color: root.art.head.colors[0]
    }

    Canvas {
        visible: root.art.head.shape === "triangle"
        x: root.headX - width / 2
        // Points up at the groove from underneath it.
        y: groove.y + groove.height / 2 - 1
        width: root.art.head.width
        height: root.art.head.height
        onVisibleChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.beginPath();
            ctx.moveTo(width / 2, 0.5);
            ctx.lineTo(width - 0.5, height * 0.5);
            ctx.lineTo(width - 0.5, height - 0.5);
            ctx.lineTo(0.5, height - 0.5);
            ctx.lineTo(0.5, height * 0.5);
            ctx.closePath();
            ctx.fillStyle = root.art.head.colors[0];
            ctx.fill();
            ctx.strokeStyle = root.art.head.border;
            ctx.stroke();
        }
    }
}
