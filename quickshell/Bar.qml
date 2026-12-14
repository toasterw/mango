import QtQuick
import QtQuick.Layouts
import Quickshell
import "components" as Components

PanelWindow {
    id: bar

    // Shell-wide active popup state passed from shell.qml
    property string activePopup: ""
    property var activePopupScreen: null
    required property var clockDate

    signal togglePopupRequested(string name)
    signal closePopupRequested(string name)

    readonly property bool isPopupHost: activePopup !== "" && activePopupScreen === bar.screen
    readonly property bool anyPopupOpen: activePopup !== ""
    readonly property int sideMaxWidth: Math.max(0, Math.floor((bar.width - clock.implicitWidth) / 2 - 16))

    Component.onDestruction: {
        if (bar.isPopupHost)
            bar.closePopupRequested("")
    }

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    color: Theme.bg

    // Click on empty bar space on any monitor dismisses any open popup
    MouseArea {
        anchors.fill: parent
        enabled: bar.anyPopupOpen
        onClicked: bar.closePopupRequested("")
    }

    // Left: per-monitor dynamic workspaces (1..9 + '+')
    Components.Workspaces {
        id: workspaces
        anchors {
            left: parent.left
            leftMargin: 8
            verticalCenter: parent.verticalCenter
        }
        width: Math.min(implicitWidth, bar.sideMaxWidth)
        clip: true
        screenName: bar.screen ? bar.screen.name : ""
    }

    // Center: 24-hour time + short date (always horizontally centered)
    Components.Clock {
        id: clock
        anchors.centerIn: parent
        date: bar.clockDate
    }

    // Right: SystemTray, Network, Bluetooth, Audio, Microphone, Brightness, Battery (if present), Logout
    Item {
        id: rightContainer
        anchors {
            right: parent.right
            rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        width: Math.min(rightRow.implicitWidth, bar.sideMaxWidth)
        height: rightRow.implicitHeight
        clip: true

        RowLayout {
            id: rightRow
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            spacing: 6

            Components.SystemTray {
                id: systemTray
                onDismissPopupsRequested: bar.closePopupRequested("")
            }

            Rectangle {
                visible: systemTray.visible
                implicitWidth: 1
                implicitHeight: 14
                color: Theme.border
                opacity: 0.6
            }

            Components.Network {
                barWindow: bar
                popupOpen: bar.isPopupHost && bar.activePopup === "network"
                onToggleRequested: bar.togglePopupRequested("network")
                onCloseRequested: bar.closePopupRequested("network")
            }

            Components.Bluetooth {
                barWindow: bar
                popupOpen: bar.isPopupHost && bar.activePopup === "bluetooth"
                onToggleRequested: bar.togglePopupRequested("bluetooth")
            }

            Components.Audio {}

            Components.Microphone {}

            Components.Brightness {
                barWindow: bar
                popupOpen: bar.isPopupHost && bar.activePopup === "brightness"
                onToggleRequested: bar.togglePopupRequested("brightness")
                onCloseRequested: bar.closePopupRequested("brightness")
            }

            Components.Battery {}

            Components.Logout {
                barWindow: bar
                popupOpen: bar.isPopupHost && bar.activePopup === "logout"
                onToggleRequested: bar.togglePopupRequested("logout")
                onCloseRequested: bar.closePopupRequested("logout")
            }
        }
    }
}
