import QtQuick
import "../config"

// 32px bg1 row that leads to another menu: icon, label, dim detail, chevron.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string detail: ""
    property color iconColor: Theme.grey2

    signal clicked()

    width: parent ? parent.width : 300
    implicitHeight: 32
    radius: Theme.radius
    color: pointer.pressed ? Theme.bg3 : pointer.containsMouse ? Theme.bg2 : Theme.bg1

    Icon {
        id: leading
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        color: root.iconColor
        font.pixelSize: Theme.icon
    }

    StyledText {
        anchors.left: leading.right
        anchors.leftMargin: 10
        anchors.right: detailText.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        font.pixelSize: Theme.label
    }

    StyledText {
        id: detailText
        anchors.right: chevron.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, root.width * 0.45)
        text: root.detail
        color: Theme.grey1
        font.pixelSize: Theme.caption
    }

    Icon {
        id: chevron
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        text: "󰅂"
        color: Theme.grey1
        font.pixelSize: 14
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
