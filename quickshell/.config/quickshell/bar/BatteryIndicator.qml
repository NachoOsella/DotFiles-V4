import QtQuick
import "../components"
import "../config"
import "../services"

ModuleButton {
    id: root

    required property string screenName

    visible: BatteryService.available
    implicitWidth: visible ? contentWidth + horizontalPadding * 2 : 0
    active: PopupManager.isRoot("energy", screenName)
    tone: BatteryService.charging ? "" : BatteryService.percentage <= 15 ? "crit" : BatteryService.percentage <= 30 ? "warn" : ""

    Icon {
        text: BatteryService.iconFor(BatteryService.percentage)
        color: BatteryService.charging ? Theme.accent : root.accentColor
        font.pixelSize: Theme.barIcon
    }

    FixedText {
        text: BatteryService.percentage + "%"
        reserve: "100%"
        color: root.textColor
        font.pixelSize: Theme.barText
    }

    onClicked: PopupManager.toggle("energy", screenName)
}
