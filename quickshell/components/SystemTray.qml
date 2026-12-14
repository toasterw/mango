import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray as TrayService
import Quickshell.Widgets
import ".."

RowLayout {
    id: root

    signal dismissPopupsRequested()

    visible: trayRepeater.count > 0
    spacing: 6

    Repeater {
        id: trayRepeater
        model: TrayService.SystemTray.items

        delegate: Item {
            id: trayDelegate
            required property var modelData

            implicitWidth: trayPill.implicitWidth
            implicitHeight: trayPill.implicitHeight

            QsMenuAnchor {
                id: menuAnchor
                menu: trayDelegate.modelData.menu
                anchor.item: trayPill
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            BarPill {
                id: trayPill
                active: menuAnchor.visible
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                onClicked: function(ev) {
                    if (ev.button === Qt.LeftButton) {
                        root.dismissPopupsRequested()
                        if (trayDelegate.modelData.onlyMenu && trayDelegate.modelData.hasMenu) {
                            if (menuAnchor.visible)
                                menuAnchor.close()
                            else
                                menuAnchor.open()
                        } else {
                            trayDelegate.modelData.activate()
                        }
                    } else if (ev.button === Qt.RightButton) {
                        if (trayDelegate.modelData.hasMenu) {
                            root.dismissPopupsRequested()
                            if (menuAnchor.visible)
                                menuAnchor.close()
                            else
                                menuAnchor.open()
                        }
                    } else if (ev.button === Qt.MiddleButton) {
                        trayDelegate.modelData.secondaryActivate()
                    }
                }

                onWheeled: function(wheel) {
                    if (wheel.angleDelta.y !== 0) {
                        trayDelegate.modelData.scroll(wheel.angleDelta.y, false)
                    } else if (wheel.angleDelta.x !== 0) {
                        trayDelegate.modelData.scroll(wheel.angleDelta.x, true)
                    }
                }

                IconImage {
                    id: trayIcon
                    anchors.centerIn: parent
                    implicitSize: 16
                    source: trayDelegate.modelData.icon || ""
                    mipmap: true
                    asynchronous: true
                    visible: Boolean(trayDelegate.modelData.icon) && status !== Image.Error
                }

                StyledText {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    visible: !trayIcon.visible
                    text: "󰣆"
                    font.pixelSize: Theme.iconSize
                    color: Theme.fgMuted
                }
            }
        }
    }
}
