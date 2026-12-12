import QtQuick

Item {
    id: root

    required property var date

    implicitWidth: label.implicitWidth + 16
    implicitHeight: 24

    StyledText {
        id: label
        anchors.centerIn: parent
        text: root.date ? Qt.formatDateTime(root.date, "HH:mm  ddd d MMM") : ""
        font.bold: true
    }
}
