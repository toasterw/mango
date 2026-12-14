import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: root

    property var barWindow: null
    property bool popupOpen: false
    signal toggleRequested()
    signal closeRequested()

    readonly property bool hasMonitors: BrightnessService.monitorCount > 0
    readonly property int displayBrightness: BrightnessService.barBrightness

    readonly property string iconText: {
        if (displayBrightness < 0) return "󰃟"
        if (displayBrightness < 35) return "󰃞"
        if (displayBrightness < 70) return "󰃟"
        return "󰃠"
    }

    onPopupOpenChanged: {
        if (popupOpen)
            BrightnessService.refreshBacklight()
    }

    onVisibleChanged: {
        if (!visible && popupOpen)
            closeRequested()
    }

    visible: !BrightnessService.initialized || hasMonitors
    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    BarPill {
        id: pill
        active: root.popupOpen

        onClicked: root.toggleRequested()
        onWheeled: function(wheel) {
            if (!root.hasMonitors || wheel.angleDelta.y === 0)
                return
            var delta = wheel.angleDelta.y > 0 ? 5 : -5
            BrightnessService.adjustAll(delta, !root.popupOpen)
        }

        StyledText {
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.iconText
            font.pixelSize: Theme.iconSize
            color: root.popupOpen
                ? Theme.accentLight
                : (root.hasMonitors ? Theme.accent : Theme.fgMuted)
        }
    }

    BarPopup {
        barWindow: root.barWindow
        anchorItem: root
        open: root.popupOpen
        popupWidth: 300
        contentComponent: brightnessContent
    }

    Component {
        id: brightnessContent

        ColumnLayout {
            spacing: 8

            // Header
            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    text: "Brightness"
                    font.pixelSize: Theme.fontSize + 1
                    font.bold: true
                    color: Theme.accent
                    Layout.fillWidth: true
                }

                // Manual refresh (re-detects displays & syncs DDC brightness)
                Rectangle {
                    implicitWidth: refreshLabel.implicitWidth + 12
                    implicitHeight: 22
                    radius: Theme.radius
                    color: BrightnessService.busy
                        ? Theme.accentDark
                        : refreshMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                    StyledText {
                        id: refreshLabel
                        anchors.centerIn: parent
                        text: BrightnessService.busy ? "Refreshing" : "Refresh"
                        font.pixelSize: Theme.fontSize - 1
                    }

                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !BrightnessService.busy
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BrightnessService.refresh()
                    }
                }
            }

            // Empty / loading placeholder
            Item {
                visible: BrightnessService.monitorCount === 0
                Layout.fillWidth: true
                implicitHeight: 48

                StyledText {
                    anchors.centerIn: parent
                    text: BrightnessService.busy
                        ? "Detecting monitors..."
                        : "No controllable displays found."
                    font.pixelSize: Theme.fontSize - 1
                    color: Theme.fgMuted
                }
            }

            // Monitor sliders
            Repeater {
                model: BrightnessService.monitors

                delegate: Rectangle {
                    id: monCard
                    required property string monId
                    required property string label
                    required property int brightness
                    required property bool isPrimary

                    Layout.fillWidth: true
                    implicitHeight: 58
                    radius: Theme.radius
                    color: Theme.surface

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        anchors.topMargin: 8
                        anchors.bottomMargin: 8
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            StyledText {
                                text: monCard.label
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            StyledText {
                                visible: monCard.isPrimary
                                text: "Main"
                                font.pixelSize: Theme.fontSize - 2
                                color: Theme.accentLight
                            }

                            StyledText {
                                text: monCard.brightness + "%"
                                font.bold: true
                            }
                        }

                        Item {
                            id: sliderArea
                            Layout.fillWidth: true
                            implicitHeight: 16

                            Rectangle {
                                id: track
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 6
                                radius: 3
                                color: Theme.surfaceHover

                                Rectangle {
                                    anchors {
                                        left: parent.left
                                        top: parent.top
                                        bottom: parent.bottom
                                    }
                                    width: parent.width * (monCard.brightness / 100.0)
                                    radius: 3
                                    color: Theme.accent
                                }
                            }

                            Rectangle {
                                id: handle
                                anchors.verticalCenter: track.verticalCenter
                                x: Math.max(0, Math.min(track.width - width, track.width * (monCard.brightness / 100.0) - width / 2))
                                width: 14
                                height: 14
                                radius: 7
                                color: (sliderMouse.pressed || sliderMouse.containsMouse) ? Theme.accentLight : Theme.fg
                                border.width: 1
                                border.color: Theme.bg
                            }

                            MouseArea {
                                id: sliderMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor

                                function updateFromX(mx) {
                                    if (track.width <= 0)
                                        return
                                    var pct = Math.round(Math.max(0, Math.min(1, mx / track.width)) * 100)
                                    BrightnessService.setMonitorBrightness(monCard.monId, pct)
                                }

                                onPressed: function(ev) { updateFromX(ev.x) }
                                onPositionChanged: function(ev) {
                                    if (pressed)
                                        updateFromX(ev.x)
                                }
                                onWheel: function(wheel) {
                                    if (wheel.angleDelta.y === 0)
                                        return
                                    var delta = wheel.angleDelta.y > 0 ? 5 : -5
                                    BrightnessService.setMonitorBrightness(monCard.monId, monCard.brightness + delta)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
