import QtQuick
import Quickshell
import ".."

BarPill {
    id: root

    property var node: null
    property var mixerCommand: ["pwvucontrol"]
    property color mutedIconColor: Theme.fgMuted
    property var iconForState: function(isMuted, pct) { return "" }

    readonly property bool hasNode: Boolean(node && node.ready && node.audio)
    readonly property bool muted: hasNode ? Boolean(node.audio.muted) : true
    readonly property real volume: (hasNode && Number.isFinite(node.audio.volume)) ? node.audio.volume : 0.0
    readonly property int volumePct: Math.round(volume * 100)

    acceptedButtons: Qt.LeftButton | Qt.RightButton

    onClicked: function(ev) {
        if (ev.button === Qt.RightButton) {
            Quickshell.execDetached(root.mixerCommand)
        } else if (root.hasNode) {
            root.node.audio.muted = !root.node.audio.muted
        }
    }

    onWheeled: function(wheel) {
        if (!root.hasNode || wheel.angleDelta.y === 0)
            return
        var step = 0.05
        var delta = wheel.angleDelta.y > 0 ? step : -step
        var next = Math.max(0.0, Math.min(1.0, root.volume + delta))
        root.node.audio.volume = next
        if (root.node.audio.muted && wheel.angleDelta.y > 0 && next > 0)
            root.node.audio.muted = false
    }

    StyledText {
        text: root.iconForState(root.muted, root.volumePct)
        font.pixelSize: Theme.iconSize
        color: root.muted ? root.mutedIconColor : Theme.accent
    }

    StyledText {
        text: root.muted ? "Mute" : (root.volumePct + "%")
        color: root.muted ? Theme.fgMuted : Theme.fg
    }
}
