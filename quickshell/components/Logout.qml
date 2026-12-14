import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

Item {
    id: root

    property var barWindow: null
    property bool popupOpen: false
    property string heldKey: ""
    readonly property real holdDuration: 0.5
    signal toggleRequested()
    signal closeRequested()

    onPopupOpenChanged: {
        if (!popupOpen)
            root.heldKey = ""
    }

    Component.onDestruction: root.heldKey = ""

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    readonly property var actions: [
        { label: "Lock",      icon: "󰌾", key: "L", qtKey: Qt.Key_L, danger: false, cmd: ["hyprlock"] },
        { label: "Logout",    icon: "󰍃", key: "E", qtKey: Qt.Key_E, danger: false, cmd: ["mmsg", "dispatch", "quit"] },
        { label: "Suspend",   icon: "󰤄", key: "U", qtKey: Qt.Key_U, danger: false, cmd: ["systemctl", "suspend"] },
        { label: "Hibernate", icon: "󰋊", key: "H", qtKey: Qt.Key_H, danger: false, cmd: ["systemctl", "hibernate"] },
        { label: "Reboot",    icon: "󰜉", key: "R", qtKey: Qt.Key_R, danger: true,  cmd: ["systemctl", "reboot"] },
        { label: "Shutdown",  icon: "󰐥", key: "S", qtKey: Qt.Key_S, danger: true,  cmd: ["systemctl", "poweroff"] }
    ]

    function findActionForEvent(ev) {
        var k = ev.text ? ev.text.toUpperCase() : ""
        for (var i = 0; i < root.actions.length; i++) {
            if (ev.key === root.actions[i].qtKey || (k !== "" && root.actions[i].key === k))
                return root.actions[i]
        }
        return null
    }

    property var pendingCmd: null

    Timer {
        id: actionDelayTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (root.pendingCmd) {
                var cmd = root.pendingCmd
                root.pendingCmd = null
                Quickshell.execDetached(cmd)
            }
        }
    }

    function triggerAction(cmd) {
        root.heldKey = ""
        root.closeRequested()
        root.pendingCmd = cmd
        actionDelayTimer.restart()
    }

    BarPill {
        id: pill
        active: root.popupOpen
        hoverColor: Theme.red
        activeColor: Theme.red

        onClicked: root.toggleRequested()

        StyledText {
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: "󰐥"
            font.pixelSize: Theme.iconSize
            color: (root.popupOpen || pill.hovered) ? Theme.bg : Theme.red
        }
    }

    BarPopup {
        id: popupHost
        barWindow: root.barWindow
        anchorItem: root
        open: root.popupOpen
        popupWidth: 210
        exclusiveFocus: true
        contentComponent: logoutContent
    }

    component ActionRow: RowLayout {
        required property var actionData
        required property color iconColor
        required property color labelColor
        required property color keyColor

        spacing: 8

        StyledText {
            text: actionData.icon
            font.pixelSize: Theme.iconSize
            color: iconColor
        }

        StyledText {
            text: actionData.label
            color: labelColor
            Layout.fillWidth: true
        }

        StyledText {
            text: actionData.key
            font.pixelSize: Theme.fontSize - 1
            color: keyColor
        }
    }

    Component {
        id: logoutContent

        ColumnLayout {
            id: actionsCol
            focus: true
            spacing: 4

            Component.onCompleted: {
                Qt.callLater(function() {
                    if (actionsCol && root.popupOpen)
                        actionsCol.forceActiveFocus()
                })
            }

            Component.onDestruction: root.heldKey = ""

            onActiveFocusChanged: {
                if (!activeFocus)
                    root.heldKey = ""
            }

            Connections {
                target: actionsCol.Window.window
                function onActiveChanged() {
                    if (actionsCol.Window.active && root.popupOpen) {
                        actionsCol.forceActiveFocus()
                    } else {
                        root.heldKey = ""
                    }
                }
            }

            Keys.onEscapePressed: root.closeRequested()

            Keys.onPressed: function(ev) {
                if (ev.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                    return
                if (ev.isAutoRepeat) {
                    ev.accepted = true
                    return
                }
                var action = root.findActionForEvent(ev)
                if (!action)
                    return
                ev.accepted = true
                if (action.danger) {
                    root.heldKey = action.key
                } else {
                    root.triggerAction(action.cmd)
                }
            }

            Keys.onReleased: function(ev) {
                if (ev.isAutoRepeat) {
                    ev.accepted = true
                    return
                }
                var action = root.findActionForEvent(ev)
                if (action && root.heldKey === action.key) {
                    ev.accepted = true
                    root.heldKey = ""
                }
            }

            Repeater {
                model: root.actions

                delegate: Rectangle {
                    id: actionItem
                    required property var modelData

                    property real holdProgress: 0.0
                    readonly property bool isHeld: modelData.danger
                        && root.popupOpen
                        && ((itemMouse.pressed && itemMouse.containsMouse) || root.heldKey === modelData.key)

                    FrameAnimation {
                        running: modelData.danger && (actionItem.isHeld || actionItem.holdProgress > 0.0)
                        onTriggered: {
                            var step = Math.min(frameTime, 0.05) / root.holdDuration
                            if (actionItem.isHeld) {
                                actionItem.holdProgress = Math.min(1.0, actionItem.holdProgress + step)
                                if (actionItem.holdProgress >= 1.0) {
                                    actionItem.holdProgress = 0.0
                                    root.triggerAction(modelData.cmd)
                                }
                            } else {
                                actionItem.holdProgress = Math.max(0.0, actionItem.holdProgress - step)
                            }
                        }
                    }

                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: Theme.radius
                    color: itemMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                    Behavior on color { ColorAnimation { duration: 100 } }

                    // Normal (unfilled) content layer
                    ActionRow {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        actionData: modelData
                        iconColor: modelData.danger ? Theme.red : Theme.accent
                        labelColor: Theme.fg
                        keyColor: Theme.fgMuted
                    }

                    // Red left-to-right hold progress bar with clipped high-contrast overlay text
                    Rectangle {
                        visible: modelData.danger && actionItem.holdProgress > 0.001
                        anchors {
                            left: parent.left
                            top: parent.top
                            bottom: parent.bottom
                        }
                        width: parent.width * actionItem.holdProgress
                        radius: Theme.radius
                        color: Theme.red
                        clip: true

                        ActionRow {
                            x: 10
                            y: 0
                            width: actionItem.width - 20
                            height: actionItem.height
                            actionData: modelData
                            iconColor: Theme.bg
                            labelColor: Theme.bg
                            keyColor: Theme.bg
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!modelData.danger)
                                root.triggerAction(modelData.cmd)
                        }
                    }
                }
            }
        }
    }
}
