import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

RowLayout {
    id: root
    required property string screenName

    spacing: 4

    // Full tag state (indices 1..9) streamed from `mmsg watch tags <screenName>`
    property var allTags: [
        { index: 1, is_active: true, is_urgent: false, layout: "", client_count: 0 }
    ]

    readonly property var tagsByIndex: {
        var map = {}
        for (var i = 0; i < allTags.length; i++) {
            var t = allTags[i]
            if (t && t.index >= 1 && t.index <= 9)
                map[t.index] = t
        }
        return map
    }

    // Lowest unused tag index 1..9 for the '+' button (-1 if all 9 exist)
    readonly property int nextUnusedIndex: {
        for (var idx = 1; idx <= 9; idx++) {
            var t = tagsByIndex[idx]
            if (!t || !(t.client_count > 0 || t.is_active || t.is_urgent))
                return idx
        }
        return -1
    }

    function switchToTag(tagIndex) {
        if (tagIndex < 1 || tagIndex > 9)
            return
        if (root.screenName !== "") {
            Quickshell.execDetached([
                "sh", "-c",
                "mmsg dispatch focusmon,\"$1\" && mmsg dispatch view,\"$2\",0",
                "sh", root.screenName, String(tagIndex)
            ])
        } else {
            Quickshell.execDetached(["mmsg", "dispatch", "view," + tagIndex + ",0"])
        }
    }

    property bool _completed: false
    property bool _restarting: false

    function restartWatcher() {
        retryTimer.stop()
        _restarting = true
        tagWatcher.running = false
        if (root.screenName !== "") {
            tagWatcher.command = ["mmsg", "watch", "tags", root.screenName]
            tagWatcher.running = true
        }
        _restarting = false
    }

    Component.onCompleted: {
        _completed = true
        restartWatcher()
    }

    onScreenNameChanged: {
        if (_completed)
            restartWatcher()
    }

    Timer {
        id: retryTimer
        interval: 1000
        repeat: false
        onTriggered: {
            if (root.screenName !== "" && !tagWatcher.running) {
                tagWatcher.command = ["mmsg", "watch", "tags", root.screenName]
                tagWatcher.running = true
            }
        }
    }

    Process {
        id: tagWatcher

        onRunningChanged: {
            if (running) {
                retryTimer.stop()
            } else if (!root._restarting && root.screenName !== "") {
                retryTimer.restart()
            }
        }

        stdout: SplitParser {
            onRead: function(line) {
                var trimmed = line.trim()
                if (trimmed.length === 0)
                    return
                try {
                    var parsed = JSON.parse(trimmed)
                    if (parsed && Array.isArray(parsed.tags)) {
                        root.allTags = parsed.tags
                    }
                } catch (e) {
                    console.warn("Workspaces: failed to parse mmsg JSON:", e)
                }
            }
        }
    }

    Repeater {
        model: 9

        delegate: Rectangle {
            required property int index
            readonly property int tagIndex: index + 1
            readonly property var tag: root.tagsByIndex[tagIndex] || null
            readonly property bool isActive: Boolean(tag && tag.is_active)
            readonly property bool isUrgent: Boolean(tag && tag.is_urgent)

            visible: Boolean(tag && (tag.client_count > 0 || tag.is_active || tag.is_urgent))
            implicitWidth: 24
            implicitHeight: 24
            radius: Theme.radius
            color: isActive
                ? Theme.accent
                : isUrgent
                    ? Theme.red
                    : wsMouse.containsMouse
                        ? Theme.surfaceHover
                        : Theme.surface

            Behavior on color {
                ColorAnimation { duration: 120 }
            }

            StyledText {
                anchors.centerIn: parent
                text: String(tagIndex)
                font.bold: isActive
                color: (isActive || isUrgent) ? Theme.bg : Theme.fg
            }

            MouseArea {
                id: wsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.switchToTag(tagIndex)
            }
        }
    }

    // '+' button to open the lowest unused workspace when fewer than 9 exist
    Rectangle {
        visible: root.nextUnusedIndex !== -1
        implicitWidth: 24
        implicitHeight: 24
        radius: Theme.radius
        color: plusMouse.containsMouse ? Theme.surfaceHover : Theme.surface
        border.width: 1
        border.color: Theme.border

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        StyledText {
            anchors.centerIn: parent
            text: "+"
            font.pixelSize: Theme.fontSize + 1
            font.bold: true
            color: plusMouse.containsMouse ? Theme.accent : Theme.fgMuted
        }

        MouseArea {
            id: plusMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.switchToTag(root.nextUnusedIndex)
        }
    }
}
