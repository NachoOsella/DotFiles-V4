import QtQuick
import QtQuick.Layouts
import "../components"
import "../config"
import "../services"

// Transient state that only appears while it matters: recording, privacy, mute, and idle inhibition.
Row {
    id: root

    required property string screenName

    height: Settings.barHeight
    spacing: 2

    component Indicator: ModuleButton {
        id: indicator

        property string icon
        property color tint: indicator.accentColor

        implicitWidth: visible ? contentWidth + horizontalPadding * 2 : 0

        Icon {
            text: indicator.icon
            color: indicator.tint
            font.pixelSize: Theme.barIcon
        }
    }

    // Recording: elapsed time, click to stop.
    ModuleButton {
        id: recording
        visible: RecordingService.running
        implicitWidth: visible ? contentWidth + horizontalPadding * 2 : 0
        tone: "crit"
        onClicked: RecordingService.stop()

        Icon {
            text: "󰻃"
            color: Theme.critical
            font.pixelSize: Theme.barIcon
        }

        FixedText {
            text: RecordingService.elapsedText
            reserve: "00:00"
            color: Theme.critical
            font.pixelSize: Theme.barText
        }
    }

    Indicator {
        visible: SessionService.screenShared
        icon: "󰹑"
        tone: "crit"
        interactive: false
    }

    // Microphone live: yellow chip. Left opens Sound, middle or right mutes.
    Indicator {
        visible: SessionService.microphoneInUse && !AudioService.microphoneMuted
        icon: "󰍬"
        tone: "warn"
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                PopupManager.toggle("sound", root.screenName);
            else
                AudioService.toggleMicrophoneMute();
        }
    }

    Indicator {
        visible: AudioService.microphoneMuted
        icon: "󰍭"
        tint: Theme.grey0
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                PopupManager.toggle("sound", root.screenName);
            else
                AudioService.toggleMicrophoneMute();
        }
    }

    Indicator {
        visible: SessionService.idleInhibited
        icon: "󰅶"
        tint: Theme.accent
        onClicked: SessionService.toggleIdleInhibit()
    }
}
