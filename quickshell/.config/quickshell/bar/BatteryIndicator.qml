import QtQuick
import "../components"
import "../config"
import "../services"

ModuleButton {
    id: root

    required property string screenName

    visible: BatteryService.available
    active: PopupManager.isOpen("control", screenName) || PopupManager.isOpen("bluetooth", screenName)

    readonly property color stateColor: BatteryService.charging ? Theme.accent
        : BatteryService.percentage <= 15 ? Theme.critical
        : BatteryService.percentage <= 30 ? Theme.warning : Theme.fg0

    Icon {
        text: BatteryService.iconFor(BatteryService.percentage)
        color: root.stateColor
        font.pixelSize: Theme.barIcon
    }

    FixedText {
        text: BatteryService.percentage + "%"
        reserve: "100%"
        color: BatteryService.percentage <= 30 && !BatteryService.charging ? root.stateColor : Theme.grey2
        font.pixelSize: Theme.barText
    }

    onClicked: PopupManager.toggle("control", screenName)
}
