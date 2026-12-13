import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

Item {
    id: root

    width: 0
    height: 0

    property var barWindow: null
    property Item anchorItem: null
    property bool open: false
    property int popupWidth: 320
    property int popupHeight: 0
    property bool exclusiveFocus: false
    property Component contentComponent: null

    readonly property alias window: loader.item

    readonly property int computedRightMargin: {
        if (!open || !barWindow || !anchorItem)
            return 8
        var bw = barWindow.width
        // Touch reactive geometry properties so margin recalculates if bar or sibling pills resize
        var _ax = anchorItem.x
        var _aw = anchorItem.width
        var _px = anchorItem.parent ? anchorItem.parent.x : 0
        var _gpx = (anchorItem.parent && anchorItem.parent.parent) ? anchorItem.parent.parent.x : 0
        var r = barWindow.itemRect(anchorItem)
        var raw = Math.round(bw - (r.x + r.width))
        var maxMargin = Math.max(8, bw - popupWidth - 8)
        return Math.max(8, Math.min(maxMargin, raw))
    }

    LazyLoader {
        id: loader
        active: root.open

        component: PanelWindow {
            id: popup

            screen: root.barWindow ? root.barWindow.screen : null
            visible: root.open
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-popup"
            WlrLayershell.keyboardFocus: (root.open && root.exclusiveFocus)
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None

            anchors {
                top: true
                right: true
            }
            margins {
                top: Theme.barHeight + 3
                right: root.computedRightMargin
            }

            implicitWidth: root.popupWidth
            implicitHeight: root.popupHeight > 0
                ? root.popupHeight
                : ((contentLoader.item ? contentLoader.item.implicitHeight : 0) + 24)

            Rectangle {
                id: popupFrame
                anchors.fill: parent
                radius: Theme.popupRadius
                color: Theme.bg
                border.width: 1
                border.color: Theme.border

                Loader {
                    id: contentLoader
                    anchors.fill: parent
                    anchors.margins: 12
                    focus: root.exclusiveFocus
                    sourceComponent: root.contentComponent
                }
            }
        }
    }
}
