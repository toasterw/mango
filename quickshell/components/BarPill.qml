import QtQuick
import ".."

Rectangle {
    id: root

    property bool active: false
    property bool interactive: true
    property color normalColor: Theme.surface
    property color hoverColor: Theme.surfaceHover
    property color activeColor: Theme.accentDark
    property int acceptedButtons: Qt.LeftButton
    readonly property alias hovered: mouse.containsMouse
    default property alias content: contentHost.data

    signal clicked(var mouseEvent)
    signal wheeled(var wheelEvent)

    implicitWidth: 24
    implicitHeight: 24
    radius: Theme.radius
    color: active
        ? activeColor
        : (interactive && mouse.containsMouse)
            ? hoverColor
            : normalColor

    Behavior on color { ColorAnimation { duration: 120 } }

    Item {
        id: contentHost
        anchors.fill: parent
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: root.interactive
        acceptedButtons: root.acceptedButtons
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        onClicked: function(ev) { root.clicked(ev) }
        onWheel: function(wheel) { root.wheeled(wheel) }
    }
}
