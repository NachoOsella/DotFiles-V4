import QtQuick
import "../config"
import "../services"

// 40px popup title. Shows a back button when the popup was opened from another menu.
Item {
    id: root

    default property alias trailingData: trailing.data
    property string title: ""
    property string detail: ""
    property bool showBack: PopupManager.canGoBack

    width: parent ? parent.width : 0
    implicitHeight: Settings.headerHeight

    IconButton {
        id: back
        visible: root.showBack
        anchors.left: parent.left
        anchors.leftMargin: -6
        anchors.verticalCenter: parent.verticalCenter
        icon: "󰅁"
        foreground: Theme.grey2
        onClicked: PopupManager.back()
    }

    Row {
        anchors.left: back.visible ? back.right : parent.left
        anchors.leftMargin: back.visible ? 2 : 0
        anchors.right: trailing.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        StyledText {
            id: titleText
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            color: Theme.fg1
            font.pixelSize: Theme.title
            font.weight: Font.DemiBold
            elide: Text.ElideNone
        }

        StyledText {
            visible: root.detail.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, Math.min(implicitWidth, parent.width - titleText.width - 8))
            text: root.detail
            color: Theme.grey1
            font.pixelSize: Theme.caption
        }
    }

    Row {
        id: trailing
        anchors.right: parent.right
        anchors.rightMargin: -4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
    }
}
