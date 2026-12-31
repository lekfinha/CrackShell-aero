import QtQuick
import Quickshell
import qs.config
import qs.services
import "nyanpick.js" as NyanPick

// Nyan Cat as the seek bar: the rainbow is what's played, the cat is the
// head, and the rest of the track is a plain thin bar so there's still
// something to aim at.
//
// There are six of these — the original cat plus the Apple, Aurora, Black
// & White, Disco and Lovely packs. They're the same animation drawn with
// different sprites, so this is one component and `variants` below is the
// only thing that differs: which directory under assets/icons/nyan the art
// comes from, how big that art is natively, and how far the cat's top sits
// above the rainbow's (negative, because every cat overhangs its rainbow).
// Everything else — six frames at 12fps, a tiling rainbow that scrolls as
// it grows — is shared.
//
// The art for the five extra packs was cut out of each pack's
// "Sprite Sheet - 768x192.png": second row (the cat faces the way we need
// it to), 16x19 rainbow tile, then the rainbow tiled back over each frame
// and subtracted to leave the cat and its tail on their own. Their
// rainbow.png is stored at 4x that — sourceSize below only ever shrinks an
// image, so a 19px tile asked for at 24px came out at 19 and wrapped.
// tileWidth/tileHeight here stay the real 16x19 either way.
//
// Everything is drawn with smooth: false — it's pixel art, and bilinear
// filtering of a 16px sprite turns it to mush.
//
// The rainbow scrolls as well as grows. Growing alone would be correct for
// a progress bar and wrong for Nyan Cat: the rainbow in the original is a
// moving thing, and a static one next to a pedalling cat looks broken. It
// scrolls by shifting a tiled Image inside a clip — tiling starts at the
// Image's own origin, so moving the origin moves the pattern, and one tile
// of padding on each side keeps the seam off-screen.
Item {
    id: root

    // 0..1.
    property real progress: 0
    property bool playing: false
    property bool dragging: false

    // Which sprite pack, keyed exactly like Settings.media.seekbar, or
    // "nyan-auto" to pick one that goes with the cover.
    property string variant: "nyan"

    // catTop is in native pixels, measured from the top of the rainbow.
    readonly property var variants: ({
            "nyan": {
                dir: "classic",
                catWidth: 137,
                catHeight: 85,
                catTop: -1,
                tileWidth: 90,
                tileHeight: 83
            },
            "nyan-apple": {
                dir: "apple",
                catWidth: 34,
                catHeight: 32,
                catTop: -11,
                tileWidth: 16,
                tileHeight: 19
            },
            "nyan-aurora": {
                dir: "aurora",
                catWidth: 34,
                catHeight: 21,
                catTop: 0,
                tileWidth: 16,
                tileHeight: 19
            },
            "nyan-bw": {
                dir: "bw",
                catWidth: 34,
                catHeight: 21,
                catTop: 0,
                tileWidth: 16,
                tileHeight: 19
            },
            "nyan-disco": {
                dir: "disco",
                catWidth: 34,
                catHeight: 24,
                catTop: -3,
                tileWidth: 16,
                tileHeight: 19
            },
            "nyan-lovely": {
                dir: "lovely",
                catWidth: 34,
                catHeight: 21,
                catTop: 0,
                tileWidth: 16,
                tileHeight: 19
            }
        })

    readonly property var art: root.variants[root.variant === "nyan-auto" ? NyanPick.forColor(MediaColors.coverPath ? MediaColors.cover?.source_color : "") : root.variant] ?? (root.variant.startsWith("nyan:") ? NyanPacks.find(root.variant.slice(5)) : null) ?? root.variants["nyan"]

    // The cat is drawn centred on the head, so half of it hangs past.
    // Seekbar keeps the head this far from either end so it never does.
    readonly property real inset: root.catWidth / 2

    // One scale for all the art keeps the cat the same height as its own
    // rainbow, which is how the originals are drawn.
    property real rainbowHeight: 24
    readonly property real artScale: rainbowHeight / root.art.tileHeight
    readonly property real catWidth: root.art.catWidth * artScale
    readonly property real catHeight: root.art.catHeight * artScale
    readonly property real tileWidth: root.art.tileWidth * artScale

    // How far the cat reaches above the rainbow, which is also how far
    // down the rainbow sits inside this item.
    readonly property real rainbowTop: Math.max(0, -root.art.catTop) * artScale

    // An imported pack has a key where a bundled one has a dir.
    readonly property string artDir: root.art.key ? "file://" + NyanPacks.dir + root.art.key + "/" : "file://" + Quickshell.shellDir + "/assets/icons/nyan/" + root.art.dir + "/"

    implicitHeight: rainbowTop + Math.max(rainbowHeight, (root.art.catTop + root.art.catHeight) * artScale)

    readonly property real headX: root.inset + root.progress * Math.max(0, root.width - root.inset * 2)

    // Six frames at 12 per second, which is what the original runs at.
    // Frozen while paused, and it also drives the rainbow's scroll, so the
    // two never drift apart.
    property int frame: 0
    Timer {
        running: root.playing
        interval: 1000 / 12
        repeat: true
        onTriggered: root.frame = (root.frame + 1) % 6
    }

    // --- what's left to play ----------------------------------------------
    Rectangle {
        y: root.rainbowTop + (root.rainbowHeight - height) / 2
        x: root.headX
        width: Math.max(0, parent.width - root.headX)
        height: 4
        radius: 2
        color: MediaColors.md3.surface_container_highest
    }

    // --- what's been played -----------------------------------------------
    Item {
        id: rainbowClip

        y: root.rainbowTop
        width: Math.max(0, root.headX)
        height: root.rainbowHeight
        clip: true

        Image {
            source: root.artDir + "rainbow.png"
            fillMode: Image.Tile
            smooth: false
            // Image.Tile repeats the source at its *native* size, not at
            // the item's — without this the tile was drawn full-size into
            // a 24px clip and all you saw was two of its six stripes.
            // sourceSize rescales the tile itself before it's repeated.
            sourceSize.width: Math.round(root.tileWidth)
            sourceSize.height: Math.round(root.rainbowHeight)
            height: parent.height
            // One tile of slack at each end: the left so the scroll has
            // somewhere to come from, the right so growing the clip never
            // exposes unpainted area between frames.
            width: parent.width + root.tileWidth * 2
            x: -root.tileWidth + (root.frame / 6) * root.tileWidth
        }
    }

    // --- the head -----------------------------------------------------------
    Image {
        source: root.artDir + "cat-" + (root.frame + 1) + ".png"
        smooth: false
        width: root.catWidth
        height: root.catHeight
        x: root.headX - root.catWidth / 2
        y: root.rainbowTop + root.art.catTop * root.artScale
        // Each frame is its own file rather than one strip: six small PNGs
        // are a few hundred bytes each and Qt caches them after the first
        // pass, so there's nothing to win by doing sprite arithmetic.
    }
}
