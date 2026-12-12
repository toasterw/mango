import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import ".."

Item {
    id: root

    property var barWindow: null
    property bool popupOpen: false
    property int maxLabelWidth: 110
    signal toggleRequested()

    function stopDiscovering() {
        if (root.adapter && root.adapter.discovering)
            root.adapter.discovering = false
    }

    onPopupOpenChanged: {
        if (!popupOpen)
            stopDiscovering()
    }

    Component.onDestruction: {
        if (popupOpen)
            stopDiscovering()
    }

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: Boolean(adapter && adapter.enabled)
    readonly property var devices: Bluetooth.devices.values

    readonly property var connectedDevices: {
        var list = []
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].connected)
                list.push(devices[i])
        }
        return list
    }

    readonly property string iconText: {
        if (!btEnabled)
            return "󰂲"
        if (connectedDevices.length > 0)
            return "󰂱"
        return "󰂯"
    }

    readonly property string labelText: {
        if (!adapter)
            return "N/A"
        if (!btEnabled)
            return "Off"
        if (connectedDevices.length === 1)
            return connectedDevices[0].name || connectedDevices[0].deviceName || connectedDevices[0].address
        if (connectedDevices.length > 1)
            return connectedDevices.length + " connected"
        return "On"
    }

    BarPill {
        id: pill
        active: root.popupOpen
        onClicked: root.toggleRequested()

        StyledText {
            text: root.iconText
            font.pixelSize: Theme.iconSize
            color: root.popupOpen
                ? (root.btEnabled ? Theme.accentLight : Theme.fg)
                : (root.btEnabled ? Theme.accent : Theme.fgMuted)
        }

        StyledText {
            text: root.labelText
            elide: Text.ElideRight
            Layout.maximumWidth: root.maxLabelWidth
        }
    }

    BarPopup {
        barWindow: root.barWindow
        anchorItem: root
        open: root.popupOpen
        popupWidth: 320
        popupHeight: 340
        contentComponent: bluetoothContent
    }

    Component {
        id: bluetoothContent

        ColumnLayout {
            spacing: 8

            // Header
            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    text: "Bluetooth"
                    font.pixelSize: Theme.fontSize + 1
                    font.bold: true
                    color: Theme.accent
                    Layout.fillWidth: true
                }

                // Scan toggle
                Rectangle {
                    visible: root.btEnabled
                    implicitWidth: scanText.implicitWidth + 12
                    implicitHeight: 22
                    radius: Theme.radius
                    color: (root.adapter && root.adapter.discovering)
                        ? Theme.accentDark
                        : scanMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                    StyledText {
                        id: scanText
                        anchors.centerIn: parent
                        text: (root.adapter && root.adapter.discovering) ? "Scanning" : "Scan"
                        font.pixelSize: Theme.fontSize - 1
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.adapter)
                                root.adapter.discovering = !root.adapter.discovering
                        }
                    }
                }

                // Power toggle
                Rectangle {
                    visible: root.adapter !== null
                    implicitWidth: pwrText.implicitWidth + 12
                    implicitHeight: 22
                    radius: Theme.radius
                    color: root.btEnabled ? Theme.accent : Theme.surface

                    StyledText {
                        id: pwrText
                        anchors.centerIn: parent
                        text: root.btEnabled ? "On" : "Off"
                        font.pixelSize: Theme.fontSize - 1
                        font.bold: root.btEnabled
                        color: root.btEnabled ? Theme.bg : Theme.fgMuted
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.adapter)
                                root.adapter.enabled = !root.adapter.enabled
                        }
                    }
                }
            }

            Item {
                visible: !root.adapter || !root.btEnabled || root.devices.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                StyledText {
                    anchors.centerIn: parent
                    width: parent.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: !root.adapter
                        ? "No Bluetooth adapter found."
                        : !root.btEnabled
                            ? "Bluetooth is turned off."
                            : (root.adapter && root.adapter.discovering)
                                ? "Scanning for devices..."
                                : "No devices found. Click Scan to discover."
                    font.pixelSize: Theme.fontSize - 1
                    color: Theme.fgMuted
                }
            }

            ListView {
                visible: root.btEnabled && root.devices.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: Bluetooth.devices

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool busyState: modelData.pairing
                        || modelData.state === BluetoothDeviceState.Connecting
                        || modelData.state === BluetoothDeviceState.Disconnecting

                    width: ListView.view ? ListView.view.width : 0
                    height: 34
                    radius: Theme.radius
                    color: devMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        StyledText {
                            text: modelData.connected ? "󰂱" : "󰂯"
                            font.pixelSize: Theme.iconSize
                            color: modelData.connected ? Theme.green : Theme.fgMuted
                        }

                        StyledText {
                            text: modelData.name || modelData.deviceName || modelData.address
                            font.bold: modelData.connected
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        StyledText {
                            visible: modelData.connected && modelData.batteryAvailable
                            text: Math.round(modelData.battery * 100) + "%"
                            font.pixelSize: Theme.fontSize - 1
                            color: Theme.fgMuted
                        }

                        StyledText {
                            text: busyState
                                ? "..."
                                : modelData.connected
                                    ? "Disconnect"
                                    : modelData.paired
                                        ? "Connect"
                                        : "Pair"
                            font.pixelSize: Theme.fontSize - 1
                            color: modelData.connected ? Theme.green : Theme.accent
                        }
                    }

                    MouseArea {
                        id: devMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (busyState)
                                return
                            if (modelData.connected) {
                                modelData.disconnect()
                            } else if (modelData.paired) {
                                modelData.connect()
                            } else {
                                modelData.pair()
                            }
                        }
                    }
                }
            }
        }
    }
}
