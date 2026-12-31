import QtQuick
import QtQuick.Effects
import qs.config
import qs.services

Item {
    id: root

    // --- styling knobs -----------------------------------------------------
    property real blurAmount: 1.0
    property real blurMax: 64
    property real dimAmount: -0.5
    property real radius: 16

    // False while the tab is parked off-screen: a live ScreencopyView
    // keeps pulling frames whether or not anyone can see them, and that
    // compositing is the shell's own share of the visualiser's cost.
    property bool active: true

    readonly property bool hasArt: Media.artUrl.length > 0

    // --- fallback ----------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        visible: !root.hasArt
        radius: root.radius

        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop {
                position: 0.0
                color: MediaColors.md3.primary_container
            }
            GradientStop {
                position: 1.0
                color: MediaColors.md3.surface_container_lowest
            }
        }
    }

    // --- the MilkDrop visualiser -------------------------------------------
    //
    // Over both of the above when it's running. It can't be drawn here: a
    // .milk preset needs an engine, and a foreign Wayland window can't be
    // embedded in a QML scene — so the engine runs on a hidden workspace
    // and this captures it, the same way the workspace switcher captures
    // its thumbnails. When it isn't running, the gradient and the artwork
    // below carry on as before.
    Item {
        anchors.fill: parent
        visible: root.active && Visualizer.available
        z: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: visualiserMask
        }

        // Cropped to fill, not fitted inside. The engine renders at the
        // monitor's shape so the full-screen view is exact — which on an
        // ultrawide left this card, which is nothing like 21:9, with a
        // black band top and bottom. A capture is a picture: it covers
        // the card and the edges go under the clip, same as a wallpaper.
        VisualizerView {
            anchors.fill: parent
            active: root.active
        }
    }

    // Rounds the capture to the card, which a raw window capture has no
    // reason to be.
    Rectangle {
        id: visualiserMask
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }

    // --- blurred artwork ---------------------------------------------------
    Item {
        anchors.fill: parent
        visible: root.hasArt

        Rectangle {
            id: maskShape
            anchors.fill: parent
            radius: root.radius
            color: "white"
            visible: false
            layer.enabled: true
        }

        Image {
            id: artSource
            anchors.fill: parent
            visible: false
            layer.enabled: true

            asynchronous: true
            source: root.hasArt ? Media.artUrl : ""
            fillMode: Image.PreserveAspectCrop
        }

        // First pass: blur the artwork.
        MultiEffect {
            id: blurredArt
            anchors.fill: parent
            visible: false
            layer.enabled: true

            source: artSource

            blurEnabled: true
            blur: root.blurAmount
            blurMax: root.blurMax

            brightness: root.dimAmount
        }

        // Second pass: apply the rounded mask.
        MultiEffect {
            anchors.fill: parent

            source: blurredArt

            maskEnabled: true
            maskSource: maskShape
        }
    }

    // A veil over all of the above, so the player's text stays readable when
    // the preset of the moment is a bright one. It covers the whole card
    // rather than sitting behind the text, because a rectangle of shade
    // following the labels around reads as a UI element; an even dimming
    // reads as the background simply being darker.
    //
    // Topmost here, but still below everything MediaTab draws after this —
    // the artwork, the controls and the metadata all sit over it.
    Rectangle {
        anchors.fill: parent
        z: 2
        radius: root.radius
        color: Qt.rgba(0, 0, 0, Settings.media.scrim)
    }
}
