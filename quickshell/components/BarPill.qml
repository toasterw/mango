import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: root

    property bool active: false
    property bool interactive: true
    property color normalColor: Theme.surface
    property color hoverColor: Theme.surfaceHover
    property color activeColor: Theme.accentDark
    property int horizontalPadding: 6
    property int acceptedButtons: Qt.LeftButton
    property alias spacing: row.spacing
    readonly property alias hovered: mouse.containsMouse
    default property alias content: row.data

    signal clicked(var mouseEvent)
    signal wheeled(var wheelEvent)

    implicitWidth: Math.max(26, row.implicitWidth + horizontalPadding * 2)
    implicitHeight: 24
    radius: Theme.radius
    color: active
        ? activeColor
        : (interactive && mouse.containsMouse)
            ? hoverColor
            : normalColor

    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5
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
