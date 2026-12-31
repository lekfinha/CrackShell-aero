import QtQuick
import QtQuick.Controls.impl
import Qt5Compat.GraphicalEffects
import Quickshell

import qs.config

// Icon
// ----
// Three independent modes — set only one:
//
// - `name`: a bundled icon from assets/icons/<name>.svg, resolved
//   relative to the shell's own root directory (Quickshell.shellDir).
//   Recolored to `color` via colorization, since these are OUR OWN
//   monochrome icons (bar glyphs, weather symbols, cpu/ram/battery,
//   power, etc.) meant to follow the generated theme.
//
// - `systemIcon`: an ALREADY-RESOLVED freedesktop icon-theme name (or
//   path), passed straight to Quickshell.iconPath with no further
//   lookup. For sources that hand you a real icon name/path directly —
//   Tray items, a DesktopEntry's own `.icon` field. Skips the `color`
//   tint entirely; showing an app's actual icon colors is the point.
//
// - `appId`: an application/desktop IDENTIFIER that is NOT guaranteed
//   to already be a valid icon-theme name — an MPRIS `desktopEntry`, a
//   Wayland toplevel's `appId`, an i3/sway `app_id`/window class. These
//   often don't match their real icon name 1:1 (e.g. Zen's desktop id
//   is "zen" but its icon is "zen-browser"), so this mode looks the id
//   up against Quickshell's desktop-entry index first — exact match via
//   byId(), then a fuzzier heuristicLookup() — and only then resolves
//   the icon it finds through Quickshell.iconPath. Deliberately does
//   NOT fall back to treating the raw id as an icon name if lookup
//   fails; a guessed name is more likely to silently resolve to the
//   wrong icon than to just not resolve. If lookup fails, only an
//   explicit `systemIconFallback` renders — otherwise nothing does.
//
// Usage (bundled, themed):
//   Icon { name: "cpu"; size: 16 }
//
// Usage (system/app icon, already resolved — Tray, Launcher):
//   Icon { systemIcon: trayItem.icon; size: 20 }
//   Icon { systemIcon: appEntry.icon; systemIconFallback: "application-x-executable" }
//
// Usage (app identifier needing resolution — Media, Workspaces preview):
//   Icon { appId: Media.activePlayer.desktopEntry; systemIconFallback: "multimedia-player" }
//   Icon { appId: toplevel.appId; systemIconFallback: "application-x-executable" }
//
// Note: assets/icons/ doesn't have any real SVGs in it yet at this stage
// of the project — `name` will just render blank (nothing crashes) until
// actual files exist there. Nothing to fix on your end; just don't be
// surprised the bundled-icon path shows nothing during early testing.

Item {
    id: root

    property string name: ""
    property string systemIcon: ""
    property string appId: ""
    // Used with systemIcon OR appId — passed straight to
    // Quickshell.iconPath's fallback parameter (systemIcon), or used as
    // the sole source if appId resolution fails (appId).
    property string systemIconFallback: ""

    property real size: 20
    property bool tint: true
    property color color: Colors.md3.on_surface

    implicitWidth: size
    implicitHeight: size

    readonly property bool isSystemIcon: systemIcon.length > 0
    readonly property bool isAppIcon: !isSystemIcon && appId.length > 0
    readonly property bool isBundledIcon: !isSystemIcon && !isAppIcon && name.length > 0

    // What the icon theme has for it, "" when it has nothing. Asked with
    // `check`, because an unchecked miss is Qt's black and magenta squares.
    readonly property string _themed: {
        if (root.isSystemIcon)
            return root._lookUp(root.systemIcon) || root._lookUp(root.systemIconFallback);
        if (root.isAppIcon)
            return root._lookUp(root._resolveAppIconName(root.appId)) || root._lookUp(root.systemIconFallback);
        return "";
    }

    // Our own icon instead: the one asked for or, when the theme came up
    // empty, `name` if there is one and the blank window if not. An appId
    // without a fallback still draws nothing, as its callers expect.
    readonly property string _bundled: {
        if (root.isBundledIcon)
            return root.name;
        if (root._themed || (root.isAppIcon && !root.systemIconFallback))
            return "";
        return root.isSystemIcon || root.isAppIcon ? root.name || "common/window" : "";
    }

    function _lookUp(icon) {
        if (!icon)
            return "";
        const path = icon.replace(/^file:\/\//, "");
        // Some programs name a file instead of an icon (Tidal): ours goes
        // first if there is one with that name.
        const installed = path.match(/^\/.*\/(?:pixmaps|icons)\/(?:.*\/)?([^/]+)\.(?:png|svg)$/);
        return installed && Quickshell.iconPath(installed[1], true) || Quickshell.iconPath(path, true);
    }

    // A bundled icon that the glossy set covers is drawn from Oxygen's art
    // instead, hue-rotated rather than tinted. Tinting would flatten it into
    // a silhouette — the gloss *is* the luminance — while rotating the hue
    // keeps every highlight and bevel and still follows the wallpaper. It
    // also keeps the icons different colours from each other, which a tint
    // toward one accent does not. Achromatic pieces (the chrome disk) don't
    // move, having no hue to turn, which is correct.
    readonly property bool isGlossyIcon: _bundled.length > 0 && IconSet.has(_bundled)
    readonly property bool _muted: IconSet.muted.indexOf(_bundled) >= 0

    // Exact match first, fuzzier fallback second — see the appId mode note
    // above for why this doesn't ever guess by returning the raw id back.
    function _resolveAppIconName(id) {
        // The count is only there to ask again once the entries are read:
        // the lookups below don't say when their answer would change.
        if (!id || DesktopEntries.applications.values.length === 0)
            return "";
        const entry = DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
        return entry?.icon || "";
    }

    // Not IconImage: with an empty source that one searches the whole icon
    // theme for a nameless icon, 10 ms each, and every glossy icon has one.
    // It was eight of the ten seconds the shell took to start.
    ColorImage {
        id: image
        anchors.fill: parent
        visible: status === Image.Ready

        source: {
            if (root._themed)
                return root._themed;

            if (root._bundled && !root.isGlossyIcon) {
                // A bare name still means .svg (how every bundled icon is
                // referenced), but a name may carry its own extension —
                // raster is the realistic format for detailed/skeuomorphic
                // art, since Qt's SVG renderer ignores filters and most
                // gradient features, so a glossy SVG renders flat or broken.
                const file = /\.(svg|png|jpg|jpeg|webp)$/i.test(root._bundled) ? root._bundled : root._bundled + ".svg";
                return "file://" + Quickshell.shellDir + "/assets/icons/" + file;
            }

            return "";
        }

        sourceSize.width: width * 2
        sourceSize.height: height * 2
        fillMode: Image.PreserveAspectFit
        smooth: true
        asynchronous: true
        color: root.tint && root._bundled ? root.color : "transparent"
    }

    // A plain Image, apart from the tintable one above, to feed the effect below.
    // Never drawn itself — an invisible source item is the documented way to
    // feed an effect.
    Image {
        id: glossy
        anchors.fill: parent
        visible: false
        source: root.isGlossyIcon ? IconSet.pathFor(root._bundled) : ""
        sourceSize.width: width * 2
        sourceSize.height: height * 2
        fillMode: Image.PreserveAspectFit
        smooth: true
        asynchronous: true
    }

    HueSaturation {
        anchors.fill: parent
        source: glossy
        visible: root.isGlossyIcon && glossy.status === Image.Ready
        hue: IconSet.isStandIn(root._bundled) ? 0 : IconSet.hueShift
        saturation: root._muted ? -1 : 0
        opacity: root._muted ? 0.6 : 1
    }
}
