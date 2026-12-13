import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import ".."

Item {
    id: root

    property var barWindow: null
    property bool popupOpen: false
    property int maxLabelWidth: 110
    signal toggleRequested()
    signal closeRequested()

    function stopScanning() {
        if (root.wifiDevice && root.wifiDevice.scannerEnabled)
            root.wifiDevice.scannerEnabled = false
    }

    onPopupOpenChanged: {
        if (!popupOpen)
            stopScanning()
    }

    Component.onDestruction: {
        if (popupOpen)
            stopScanning()
    }

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    readonly property var allDevices: Networking.devices.values

    readonly property var wiredDevice: {
        var fallback = null
        for (var i = 0; i < allDevices.length; i++) {
            if (allDevices[i].type === DeviceType.Wired) {
                if (allDevices[i].connected)
                    return allDevices[i]
                if (!fallback)
                    fallback = allDevices[i]
            }
        }
        return fallback
    }

    readonly property var wifiDevice: {
        var fallback = null
        for (var i = 0; i < allDevices.length; i++) {
            if (allDevices[i].type === DeviceType.Wifi) {
                if (allDevices[i].connected)
                    return allDevices[i]
                if (!fallback)
                    fallback = allDevices[i]
            }
        }
        return fallback
    }

    readonly property bool wiredConnected: Boolean(wiredDevice && wiredDevice.connected)

    readonly property var activeWifiNetwork: {
        if (!wifiDevice || !wifiDevice.networks)
            return null
        var nets = wifiDevice.networks.values
        for (var i = 0; i < nets.length; i++) {
            if (nets[i].connected)
                return nets[i]
        }
        return null
    }

    readonly property int wifiNetworkCount: (wifiDevice && wifiDevice.networks) ? wifiDevice.networks.values.length : 0

    function signalIcon(strength) {
        if (strength >= 0.75) return "󰤨"
        if (strength >= 0.50) return "󰤥"
        if (strength >= 0.25) return "󰤢"
        return "󰤟"
    }

    readonly property string iconText: {
        if (wiredConnected)
            return "󰈀"
        if (!Networking.wifiEnabled)
            return "󰤮"
        if (!activeWifiNetwork)
            return "󰤯"
        return signalIcon(activeWifiNetwork.signalStrength)
    }

    readonly property string labelText: {
        if (wiredConnected)
            return "Eth"
        if (!Networking.wifiEnabled)
            return "Off"
        if (activeWifiNetwork)
            return activeWifiNetwork.name
        return "Offline"
    }

    BarPill {
        id: pill
        active: root.popupOpen
        onClicked: root.toggleRequested()

        StyledText {
            text: root.iconText
            font.pixelSize: Theme.iconSize
            color: root.popupOpen
                ? ((root.wiredConnected || (Networking.wifiEnabled && root.activeWifiNetwork)) ? Theme.accentLight : Theme.fg)
                : ((root.wiredConnected || (Networking.wifiEnabled && root.activeWifiNetwork)) ? Theme.accent : Theme.fgMuted)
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
        popupHeight: 360
        contentComponent: networkContent
    }

    Component {
        id: networkContent

        ColumnLayout {
            spacing: 8

            // Header row
            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    text: "Network"
                    font.pixelSize: Theme.fontSize + 1
                    font.bold: true
                    color: Theme.accent
                    Layout.fillWidth: true
                }

                // Scan toggle (when Wi-Fi device exists and is enabled)
                Rectangle {
                    visible: root.wifiDevice !== null && Networking.wifiEnabled
                    implicitWidth: scanLabel.implicitWidth + 12
                    implicitHeight: 22
                    radius: Theme.radius
                    color: (root.wifiDevice && root.wifiDevice.scannerEnabled)
                        ? Theme.accentDark
                        : scanMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                    StyledText {
                        id: scanLabel
                        anchors.centerIn: parent
                        text: (root.wifiDevice && root.wifiDevice.scannerEnabled) ? "Scanning" : "Scan"
                        font.pixelSize: Theme.fontSize - 1
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.wifiDevice)
                                root.wifiDevice.scannerEnabled = !root.wifiDevice.scannerEnabled
                        }
                    }
                }

                // Wi-Fi toggle
                Rectangle {
                    visible: root.wifiDevice !== null
                    implicitWidth: wifiToggleLabel.implicitWidth + 12
                    implicitHeight: 22
                    radius: Theme.radius
                    color: Networking.wifiEnabled ? Theme.accent : Theme.surface

                    StyledText {
                        id: wifiToggleLabel
                        anchors.centerIn: parent
                        text: Networking.wifiEnabled ? "Wi-Fi On" : "Wi-Fi Off"
                        font.pixelSize: Theme.fontSize - 1
                        font.bold: Networking.wifiEnabled
                        color: Networking.wifiEnabled ? Theme.bg : Theme.fgMuted
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                }
            }

            // Wired Ethernet status
            Rectangle {
                visible: root.wiredDevice !== null
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.radius
                color: Theme.surface

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    StyledText {
                        text: "󰈀"
                        font.pixelSize: Theme.iconSize
                        color: root.wiredConnected ? Theme.green : Theme.fgMuted
                    }

                    StyledText {
                        text: root.wiredDevice ? ("Ethernet (" + root.wiredDevice.name + ")") : "Ethernet"
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    StyledText {
                        text: root.wiredConnected ? "Connected" : "Unplugged"
                        font.pixelSize: Theme.fontSize - 1
                        color: root.wiredConnected ? Theme.green : Theme.fgMuted
                    }
                }
            }

            // Wi-Fi status placeholder when disabled, missing, or empty
            Item {
                visible: root.wifiDevice === null || !Networking.wifiEnabled || root.wifiNetworkCount === 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                StyledText {
                    anchors.centerIn: parent
                    width: parent.width - 16
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: root.wifiDevice === null
                        ? "No Wi-Fi adapter found."
                        : !Networking.wifiEnabled
                            ? "Wi-Fi is turned off."
                            : (root.wifiDevice && root.wifiDevice.scannerEnabled)
                                ? "Scanning for networks..."
                                : "No networks found. Click Scan to search."
                    font.pixelSize: Theme.fontSize - 1
                    color: Theme.fgMuted
                }
            }

            // Wi-Fi networks list
            ListView {
                visible: root.wifiDevice !== null && Networking.wifiEnabled && root.wifiNetworkCount > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: (root.wifiDevice && root.wifiDevice.networks) ? root.wifiDevice.networks : null

                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view ? ListView.view.width : 0
                    height: 32
                    radius: Theme.radius
                    color: netMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        StyledText {
                            text: root.signalIcon(modelData.signalStrength)
                            font.pixelSize: Theme.iconSize
                            color: modelData.connected ? Theme.green : Theme.accent
                        }

                        StyledText {
                            text: modelData.name || "<Hidden>"
                            font.bold: modelData.connected
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        StyledText {
                            text: modelData.stateChanging
                                ? "..."
                                : modelData.connected
                                    ? "Disconnect"
                                    : modelData.known
                                        ? "Connect"
                                        : "New"
                            font.pixelSize: Theme.fontSize - 1
                            color: modelData.connected ? Theme.green : Theme.fgMuted
                        }
                    }

                    MouseArea {
                        id: netMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.stateChanging)
                                return
                            if (modelData.connected) {
                                modelData.disconnect()
                            } else if (modelData.known) {
                                modelData.connect()
                            } else {
                                root.closeRequested()
                                Quickshell.execDetached(["kitty", "-e", "nmtui"])
                            }
                        }
                    }
                }
            }

            // Footer action for nmtui (passwords / VPN / static IPs)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 28
                radius: Theme.radius
                color: nmtuiMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                border.width: 1
                border.color: Theme.border

                StyledText {
                    anchors.centerIn: parent
                    text: "Open Network Manager (nmtui)"
                    font.pixelSize: Theme.fontSize - 1
                    color: Theme.accent
                }

                MouseArea {
                    id: nmtuiMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.closeRequested()
                        Quickshell.execDetached(["kitty", "-e", "nmtui"])
                    }
                }
            }
        }
    }
}
