import QtQuick
import Quickshell
import ".."

BarPill {
    id: root

    property var node: null
    property var mixerCommand: ["pwvucontrol"]
    property string osdFlag: "--output-volume"
    property color mutedIconColor: Theme.fgMuted
    property var iconForState: function(isMuted, pct) { return "" }

    readonly property bool hasNode: Boolean(node && node.ready && node.audio)
    readonly property bool muted: hasNode ? Boolean(node.audio.muted) : true
    readonly property real volume: (hasNode && Number.isFinite(node.audio.volume)) ? node.audio.volume : 0.0
    readonly property int volumePct: Math.round(volume * 100)

    acceptedButtons: Qt.LeftButton | Qt.RightButton

    onClicked: function(ev) {
        if (ev.button === Qt.LeftButton) {
            Quickshell.execDetached(root.mixerCommand)
        } else if (ev.button === Qt.RightButton && root.hasNode) {
            Quickshell.execDetached(["swayosd-client", root.osdFlag, "mute-toggle"])
        }
    }

    onWheeled: function(wheel) {
        if (!root.hasNode || wheel.angleDelta.y === 0)
            return
        var action = wheel.angleDelta.y > 0 ? "raise" : "lower"
        Quickshell.execDetached(["swayosd-client", root.osdFlag, action])
    }

    StyledText {
        anchors.fill: parent
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.iconForState(root.muted, root.volumePct)
        font.pixelSize: Theme.iconSize
        color: root.muted ? root.mutedIconColor : Theme.accent
    }
}
