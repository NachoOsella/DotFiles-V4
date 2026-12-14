import QtQuick
import "../components"
import "../config"
import "../services"

// Only visible under memory pressure; opens the System menu sorted by memory.
ModuleButton {
    id: root

    required property string screenName

    visible: SystemService.memoryPercentage >= Settings.memoryWarningRatio
    implicitWidth: visible ? contentWidth + horizontalPadding * 2 : 0
    active: PopupManager.isRoot("system", screenName)
    tone: active ? "" : SystemService.memoryPercentage >= 0.9 ? "crit" : "warn"

    Icon {
        text: ""
        color: root.accentColor
        font.pixelSize: Theme.barIcon
    }

    FixedText {
        text: Math.round(SystemService.memoryPercentage * 100) + "%"
        reserve: "100%"
        color: root.textColor
        font.pixelSize: Theme.barText
    }

    onClicked: function(mouse) {
        if (mouse.button !== Qt.LeftButton)
            return;
        SystemService.processSort = "memory";
        PopupManager.toggle("system", screenName);
    }
}
