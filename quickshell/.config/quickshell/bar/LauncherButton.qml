import QtQuick
import Quickshell
import "../components"
import "../config"

ModuleButton {
    implicitWidth: Settings.barHeight + 4

    Icon {
        text: "\uf303"
        color: Theme.accent
        font.pixelSize: 19
    }

    onClicked: Quickshell.execDetached(Settings.launcherCommand)
}
