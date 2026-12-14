import QtQuick
import "../components"
import "../config"
import "../services"

// Square chip that opens the control center. Stays tinted while a menu pushed from it is open.
ModuleButton {
    id: root

    required property string screenName

    implicitWidth: 28
    horizontalPadding: 0
    active: PopupManager.isRoot("control", screenName)

    Icon {
        text: "󰒓"
        color: root.active ? Theme.accent : Theme.fg0
        font.pixelSize: Theme.barIcon
    }

    onClicked: PopupManager.toggle("control", screenName)
}
