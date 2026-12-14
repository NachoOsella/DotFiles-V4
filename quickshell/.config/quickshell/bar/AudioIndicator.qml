import QtQuick
import Quickshell
import "../components"
import "../config"
import "../services"

ModuleButton {
    id: root

    required property string screenName

    active: PopupManager.isRoot("sound", screenName)
    tone: AudioService.muted && !active ? "warn" : ""

    Icon {
        text: AudioService.volumeIcon(AudioService.volume, AudioService.muted)
        color: root.active ? Theme.accent : AudioService.muted ? Theme.warning : Theme.fg0
        font.pixelSize: Theme.barIcon
    }

    FixedText {
        text: AudioService.muted ? "mute" : Math.round(AudioService.volume * 100) + "%"
        reserve: "100%"
        color: root.textColor
        font.pixelSize: Theme.barText
    }

    onClicked: function(mouse) {
        if (mouse.button === Qt.MiddleButton)
            AudioService.toggleMute();
        else if (mouse.button === Qt.RightButton)
            Quickshell.execDetached(["pavucontrol"]);
        else
            PopupManager.toggle("sound", screenName);
    }
    onWheel: wheel => AudioService.adjustVolume((wheel.angleDelta.y > 0 ? 1 : -1) * Settings.volumeStep / 100)
}
