import QtQuick
import QtQuick.Effects
import Quickshell

import qs.config

// A photo inside an Account User Picture frame.
//
// The frames are 190x190 with the photo hole in a different place in each
// one, so nothing here is hardcoded: Skins.frameWindow(name) gives the hole
// as { x, y, w, h } in canvas units and everything scales by size/canvas.
// Getting this wrong is what made an earlier attempt put a frame far too
// small around the photo, with the photo hanging out of every side.
//
// "none" (or a name that isn't on disk) draws the photo on its own, square,
// with no frame.
Item {
    id: root

    // file:// URL, or a bare path — "~" is expanded.
    property string source: ""
    property string frame: Skins.profileFrame
    property real size: 180

    // Rounding applied to the photo when there's no frame. Ignored when
    // there is one: the frame's own hole is the shape.
    property real radius: 0

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    readonly property var win: Skins.frameWindow(root.frame)
    readonly property real unit: root.size / Skins.frameCanvas

    function resolve(path) {
        if (!path)
            return "";
        if (path.startsWith("file://") || path.startsWith("qrc:") || path.startsWith("image:"))
            return path;
        const expanded = path.startsWith("~") ? Quickshell.env("HOME") + path.slice(1) : path;
        return "file://" + expanded;
    }

    Image {
        id: photo

        // Inside the frame's hole when there is one, filling the item when
        // there isn't.
        x: root.win ? root.win.x * root.unit : 0
        y: root.win ? root.win.y * root.unit : 0
        width: root.win ? root.win.w * root.unit : root.size
        height: root.win ? root.win.h * root.unit : root.size

        source: root.resolve(root.source)
        // Crop rather than letterbox: the hole is very nearly square and a
        // portrait photo fitted into it would sit on bars of background.
        fillMode: Image.PreserveAspectCrop
        // Only ever shrinks (sourceSize can't enlarge), so a 2000px photo
        // isn't kept around at full size for a 128px hole.
        sourceSize.width: width * 2
        sourceSize.height: height * 2
        asynchronous: true

        // Visible directly only when it isn't being masked, since a
        // MultiEffect source has to stay out of normal compositing.
        visible: root.radius <= 0 || root.win !== null
        clip: true
    }

    // Rounded corners for the frameless case. MultiEffect reads the mask's
    // alpha from a rendered texture, so the mask needs layer.enabled — a
    // plain Rectangle has no texture of its own.
    Rectangle {
        id: mask

        anchors.fill: photo
        radius: root.radius
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: photo
        source: photo
        maskEnabled: true
        maskSource: mask
        visible: root.radius > 0 && root.win === null
    }

    Image {
        anchors.fill: parent
        source: root.win ? Skins.assets + "frames/" + root.frame + ".png" : ""
        visible: root.win !== null
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
        asynchronous: true
        // Full-colour glass artwork; tinting it would flatten the gloss.
    }
}
