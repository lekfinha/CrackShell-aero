import QtQuick
import qs.config
import qs.services
import qs.widgets

// The media tab's own settings, in sections: first which skin the player
// wears, then whatever that skin has to set.
//
// A skin owns the whole tab, so the sections below it only appear when
// they mean something — the seek bar is the default skin's, and Headspace
// draws its own. That's also why the entries are named here rather than
// discovered: a key needs a human name and a line saying what it is.
AnchoredPopup {
    id: root

    panelColor: MediaColors.md3.surface
    panelBorderColor: MediaColors.md3.outline_variant

    property real popupContentWidth: 260

    readonly property var skins: [
        {
            key: "default",
            name: Strings.tr("skin.default"),
            note: Strings.tr("skin.default.note")
        },
        {
            key: "headspace",
            name: Strings.tr("skin.headspace"),
            note: Strings.tr("skin.headspace.note")
        },
        {
            key: "cerulean",
            name: Strings.tr("skin.cerulean"),
            note: Strings.tr("skin.cerulean.note")
        },
        {
            key: "half-life-2",
            name: Strings.tr("skin.halflife"),
            note: Strings.tr("skin.halflife.note")
        },
        {
            key: "goo",
            name: Strings.tr("skin.goo"),
            note: Strings.tr("skin.goo.note")
        },
        {
            key: "nfs",
            name: Strings.tr("skin.nfs"),
            note: Strings.tr("skin.nfs.note")
        },
        {
            key: "optik",
            name: Strings.tr("skin.optik"),
            note: Strings.tr("skin.optik.note")
        },
        {
            key: "nature",
            name: Strings.tr("skin.nature"),
            note: Strings.tr("skin.nature.note")
        }
    ]

    function _seekbar(key, strings) {
        return {
            key: key,
            name: Strings.tr(strings),
            note: Strings.tr(strings + ".note")
        };
    }

    readonly property var seekbars: [
        _seekbar("retro-aero", "seek.aero"),
        _seekbar("retro-luna", "seek.luna"),
        _seekbar("retro-aqua", "seek.aqua"),
        _seekbar("retro-youtube", "seek.youtube"),
        _seekbar("retro-youtube10", "seek.youtube10"),
        _seekbar("retro-wmp", "seek.wmp"),
        _seekbar("retro-winamp", "seek.winamp"),
        _seekbar("retro-itunes", "seek.itunes"),
        _seekbar("retro-quicktime", "seek.quicktime"),
        _seekbar("nyan", "seek.nyan"),
        _seekbar("nyan-auto", "seek.nyan.auto"),
        _seekbar("nyan-apple", "seek.nyan.apple"),
        _seekbar("nyan-aurora", "seek.nyan.aurora"),
        _seekbar("nyan-bw", "seek.nyan.bw"),
        _seekbar("nyan-disco", "seek.nyan.disco"),
        _seekbar("nyan-lovely", "seek.nyan.lovely")
    ].filter(bar => !bar.key.startsWith("nyan") || Skins.hasNyan(bar.key)).concat(NyanPacks.packs.map(pack => ({
                key: "nyan:" + pack.key,
                name: pack.name,
                note: pack.note || Strings.tr("nyan.imported"),
                removable: true
            })))

    function _removeSeekbar(key) {
        if (Settings.media.seekbar === key)
            Settings.media.seekbar = "retro-aero";
        NyanPacks.remove(key.slice(5));
    }

    Column {
        width: root.popupContentWidth
        spacing: 2
        topPadding: 8
        bottomPadding: 10
        leftPadding: 12
        rightPadding: 12

        // One scroll for the lot: together they're taller than the screen.
        Flickable {
            width: root.popupContentWidth - 24
            height: Math.min(contentHeight, 520)
            contentHeight: lists.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: lists

                // The seek bar is the default skin's; the others draw theirs.
                readonly property bool bars: Skins.mediaSkin === "default"

                width: parent.width

                SettingsSection {
                    width: parent.width
                    title: Strings.tr("skin.title")
                    visible: entries.length > 1
                    entries: root.skins.filter(skin => skin.key === "default" || Skins.has(skin.key))
                    current: Skins.mediaSkin
                    choose: key => Settings.media.skin = key
                }

                SettingsSection {
                    width: parent.width
                    visible: lists.bars
                    title: Strings.tr("seek.title")
                    entries: root.seekbars
                    current: root.seekbars.some(bar => bar.key === Skins.seekbar) ? Skins.seekbar : "retro-aero"
                    choose: key => Settings.media.seekbar = key
                    remove: root._removeSeekbar
                }

                SettingsSection {
                    width: parent.width
                    visible: lists.bars && !Skins.seekbar.startsWith("nyan")
                    title: Strings.tr("seek.color")
                    entries: [root._seekbar("cover", "seek.color.cover"), root._seekbar("own", "seek.color.own")]
                    current: Settings.media.seekbarTint ? "cover" : "own"
                    choose: key => Settings.media.seekbarTint = key === "cover"
                }
            }
        }

        ImportNyan {
            width: root.popupContentWidth - 24
            visible: Skins.mediaSkin === "default"
        }
    }
}
