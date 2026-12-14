import QtQuick
import "../components"
import "../config"
import "../services"

ModuleButton {
    id: root

    required property string screenName

    implicitWidth: 28
    horizontalPadding: 0
    // Last module: the screen's right edge opens it too.
    extendRight: Settings.barPadding
    active: PopupManager.isRoot("power", screenName)

    Icon {
        text: ""
        color: root.active ? Theme.accent : root.hovered ? Theme.critical : Theme.grey1
        font.pixelSize: Theme.barIcon - 1
    }

    onClicked: PopupManager.toggle("power", screenName)
}
