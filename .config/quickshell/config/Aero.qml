pragma Singleton

import QtQuick
import Quickshell

// Aero
// ----
// Fixed glass palette for the Frutiger Aero styling, deliberately separate
// from Colors (which matugen regenerates from the wallpaper).
//
// These surfaces exist to sit behind fixed full-colour artwork — white
// clouds, a yellow sun, blue rain — which only reads on a dark, cool
// ground. Letting those panels follow the generated theme would put that
// artwork on whatever hue the current wallpaper produced, so the *hue* is
// pinned. The translucency is not: it comes from the same setting every
// other panel uses, because a pinned hue is no reason to be opaque.
//
// IMPORTANT: this is translucency, not blur. A layer-shell surface can't
// blur its own backdrop — the frosting is Hyprland's `blur-quickshell`
// layer rule (hypr/config/rules.lua). Turn that rule off and these go from
// frosted to plain tinted glass.
Singleton {
    id: root

    // How much of the backdrop a panel covers, 0..1. Exposed because the
    // right value depends on the wallpaper as much as on taste: a busy photo
    // needs more cover than a flat one. Same knob, same reasoning, as
    // bar.glassOpacity.
    readonly property real panelOpacity: Settings.panel.glassOpacity

    // Cards sitting INSIDE a panel get far less, because the two multiply:
    // a card at panelOpacity over a panel at panelOpacity leaves only
    // (1-p)² of the wallpaper visible, which is why those cards used to read
    // as solid blocks however translucent the panel around them was.
    readonly property real cardOpacity: Settings.panel.cardOpacity

    // The pinned hues. Use the `glass*` properties below rather than these —
    // these are just where the colour is written down.
    readonly property color glassTopHue: "#2b3c49"
    readonly property color glassBottomHue: "#0c161d"

    // cardOpacity, not panelOpacity: every surface painted with these sits
    // inside the InfoPanel, so it is a card by position even when it's the
    // dominant thing on its tab.
    function _translucent(hue) {
        return Qt.rgba(hue.r, hue.g, hue.b, root.cardOpacity);
    }

    readonly property color glassTop: root._translucent(root.glassTopHue)
    readonly property color glassBottom: root._translucent(root.glassBottomHue)
    readonly property color glassRim: "#60798a"

    // Hairline along a panel's top edge — the single highlight that makes
    // these surfaces read as glass rather than as flat dark rectangles.
    readonly property color highlight: "#47ffffff"

    // Separator between forecast columns, as in the reference gadget.
    readonly property color divider: "#2a3f4d"

    readonly property color textBright: "#f2f7fa"
    readonly property color textMuted: "#aebecb"
    readonly property color textFaint: "#7e93a3"
}
