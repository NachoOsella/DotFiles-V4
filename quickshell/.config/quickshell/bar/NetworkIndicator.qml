import QtQuick
import "../components"
import "../config"
import "../services"

ModuleButton {
    id: root

    required property string screenName

    active: PopupManager.isRoot("network", screenName)
    tone: !NetworkService.connected && NetworkService.wifiEnabled && !active ? "warn" : ""

    Icon {
        text: NetworkService.wiredConnected ? "󰈀" : NetworkService.wifiIcon(NetworkService.signalStrength)
        color: root.active ? Theme.accent : NetworkService.connected ? Theme.fg0 : NetworkService.wifiEnabled ? Theme.warning : Theme.grey0
        font.pixelSize: Theme.barIcon
    }

    onClicked: function(mouse) {
        if (mouse.button === Qt.LeftButton)
            PopupManager.toggle("network", screenName);
    }
}
