import QtQuick
import qs.config
import qs.services
import qs.widgets

// The album cover, square and bare: no rounded corners, no outline, nothing
// drawn over or around it.
//
// This used to be a spinning disc, which needed the whole square-image /
// round-mask dance (a hidden Rectangle as a MultiEffect maskSource, plus a
// border-only Rectangle on top for the ring, plus a 1px inset so the mask's
// anti-aliased edge couldn't leak a sliver of square corner). With the shape
// gone none of that has anything left to do — cover art is already square,
// and the MilkDrop background behind it is busy enough without a frame
// competing with it. A plain Image with PreserveAspectCrop is the whole
// widget now; the disc is in the history if it's ever wanted back.
Item {
    id: root

    property real size: 160

    implicitWidth: size
    implicitHeight: size

    readonly property bool hasArt: Media.artUrl.length > 0

    Image {
        anchors.fill: parent
        visible: root.hasArt
        asynchronous: true
        source: root.hasArt ? Media.artUrl : ""
        // Cover-fit + centered, cropping overflow rather than letterboxing.
        fillMode: Image.PreserveAspectCrop
    }

    // Stand-in when the player reports no artwork, so the spot reads as "a
    // cover goes here" rather than a hole in the panel.
    //
    // The disc-and-note out of Windows 7's imageres.dll, which is the same
    // picture Media Player itself put there — the flat note glyph that used
    // to sit here read as pixel art next to everything else in this tab.
    // Full-colour artwork, hence tint: false, and it sits on a plate drawn
    // from the album palette so the hole still belongs to the panel.
    Rectangle {
        anchors.fill: parent
        visible: !root.hasArt
        color: MediaColors.md3.surface_container_high

        Image {
            anchors.centerIn: parent
            width: Math.round(parent.width * 0.6)
            height: width
            source: Skins.has("media/aero") ? Skins.assets + "media/aero/album-placeholder.png" : "file://" + IconSet.oxygenRoot + "128x128/devices/media-optical-audio.png"
            // Only ever shrinks — the source is 256px.
            sourceSize.width: width * 2
            sourceSize.height: height * 2
            asynchronous: true
            opacity: 0.85
        }
    }
}
