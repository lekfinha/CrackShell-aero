import QtQuick
import qs.services

// A skin's seek bar: only seeks when it's let go.
SkinSlider {
    id: root

    property real dragged: 0
    readonly property real played: Media.length > 0 ? Math.max(0, Math.min(1, Media.position / Media.length)) : 0

    max: 1
    wheelStep: 0
    enabled: Media.length > 0 && Media.canSeek
    value: pressed ? dragged : played
    onMoved: value => dragged = value
    onReleased: Media.seek(dragged * Media.length)
}
