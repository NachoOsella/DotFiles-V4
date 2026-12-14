import QtQuick
import "../components"
import "../config"
import "../services"

// Visible while Bluetooth is on. Shows how many devices are connected.
ModuleButton {
    id: root

    required property string screenName
    readonly property int connectedCount: BluetoothService.connectedDevices.length

    visible: BluetoothService.enabled
    implicitWidth: visible ? contentWidth + horizontalPadding * 2 : 0
    active: PopupManager.isRoot("bluetooth", screenName)

    Icon {
        text: root.connectedCount > 0 ? "󰂱" : "󰂯"
        color: root.active ? Theme.accent : root.connectedCount > 0 ? Theme.fg0 : Theme.grey0
        font.pixelSize: Theme.barIcon
    }

    StyledText {
        visible: root.connectedCount > 0
        text: root.connectedCount
        color: root.textColor
        font.pixelSize: Theme.barText
    }

    onClicked: PopupManager.toggle("bluetooth", screenName)
}
