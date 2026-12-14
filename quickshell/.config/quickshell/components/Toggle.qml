import QtQuick
import "../config"

// Split control-center tile. The left part toggles; the 30px chevron on the right opens the menu.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string detail: ""
    property bool checked: false
    property bool enabled: true
    property bool hasMenu: false

    signal toggled()
    signal menuRequested()

    implicitHeight: Settings.tileHeight
    radius: Theme.radius
    clip: true
    color: checked ? Theme.activeFill : Theme.bg1
    opacity: enabled ? 1 : 0.4

    Behavior on color {
        ColorAnimation { duration: Settings.animationFast; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: menuPart.visible ? menuPart.left : parent.right
        radius: Theme.radius
        color: mainPointer.pressed ? Theme.bg3 : mainPointer.containsMouse ? (root.checked ? Theme.activeFillHover : Theme.bg2) : Theme.transparent

        Icon {
            id: tileIcon
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            text: root.icon
            color: root.checked ? Theme.accent : Theme.grey1
            font.pixelSize: Theme.iconLarge
        }

        Column {
            anchors.left: tileIcon.right
            anchors.leftMargin: 10
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            StyledText {
                width: parent.width
                text: root.label
                color: root.checked ? Theme.fg1 : Theme.fg0
                font.pixelSize: Theme.label
                font.weight: Font.DemiBold
            }

            StyledText {
                width: parent.width
                visible: text.length > 0
                text: root.detail
                color: root.checked ? Theme.grey2 : Theme.grey1
                font.pixelSize: Theme.caption
            }
        }

        MouseArea {
            id: mainPointer
            anchors.fill: parent
            enabled: root.enabled
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: mouse => {
                if (root.hasMenu && mouse.button === Qt.RightButton)
                    root.menuRequested();
                else
                    root.toggled();
            }
        }
    }

    Rectangle {
        id: menuPart
        visible: root.hasMenu
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 30
        radius: Theme.radius
        color: menuPointer.pressed ? Theme.bg3 : menuPointer.containsMouse ? (root.checked ? Theme.activeFillHover : Theme.bg2) : Theme.transparent

        // 1px bg0 divider between the two hit areas.
        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 1
            color: Theme.bg0
        }

        Icon {
            anchors.centerIn: parent
            text: "󰅂"
            color: root.checked ? Theme.accent : Theme.grey1
            font.pixelSize: 15
        }

        MouseArea {
            id: menuPointer
            anchors.fill: parent
            enabled: root.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.menuRequested()
        }
    }
}
