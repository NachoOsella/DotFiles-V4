import QtQuick
import "../components"
import "../config"
import "../services"

// Bell with the unread count. Dimmed when empty or in Do Not Disturb.
ModuleButton {
    id: root

    required property string screenName
    readonly property int count: NotificationService.count

    active: PopupManager.isRoot("notifications", screenName)

    Icon {
        text: NotificationService.doNotDisturb ? "󰂛" : root.count > 0 ? "󰂚" : "󰂜"
        color: root.active ? Theme.accent : NotificationService.doNotDisturb || root.count === 0 ? Theme.grey0 : Theme.fg0
        font.pixelSize: Theme.barIcon
    }

    StyledText {
        visible: root.count > 0 && !NotificationService.doNotDisturb
        text: root.count
        color: root.textColor
        font.pixelSize: Theme.barText
    }

    onClicked: function(mouse) {
        if (mouse.button === Qt.MiddleButton)
            NotificationService.doNotDisturb = !NotificationService.doNotDisturb;
        else
            PopupManager.toggle("notifications", screenName);
    }
}
