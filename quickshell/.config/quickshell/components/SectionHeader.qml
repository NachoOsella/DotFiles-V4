import QtQuick
import "../config"

// Uppercase section label with an optional note and trailing controls. With `link` set the whole
// header is a button with a chevron (e.g. "System ›" in the control center).
Item {
    id: root

    default property alias trailingData: trailing.data
    property string text: ""
    property string note: ""
    property bool link: false

    signal clicked()

    width: parent ? parent.width : 300
    implicitHeight: 24

    SectionLabel {
        id: label
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: root.link && pointer.containsMouse ? Theme.fg1 : Theme.grey1
    }

    Row {
        id: trailing
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        StyledText {
            visible: root.note.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.note
            color: Theme.grey1
            font.pixelSize: Theme.caption
        }

        Icon {
            visible: root.link
            anchors.verticalCenter: parent.verticalCenter
            text: "󰅂"
            color: pointer.containsMouse ? Theme.fg1 : Theme.grey1
            font.pixelSize: 13
        }
    }

    MouseArea {
        id: pointer
        z: -1
        anchors.fill: parent
        enabled: root.link
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
