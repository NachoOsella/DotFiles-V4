pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../components"
import "../config"
import "../services"

// Sound: output and input devices with their levels, then per-application volume.
PopupSurface {
    id: root

    popupName: "sound"

    function deviceIcon(node: var, input: bool): string {
        const text = ((node.description || "") + " " + (node.name || "")).toLowerCase();
        if (text.indexOf("bluez") >= 0 || text.indexOf("headset") >= 0 || text.indexOf("headphone") >= 0)
            return "󰋋";
        if (text.indexOf("hdmi") >= 0 || text.indexOf("displayport") >= 0)
            return "󰡁";
        return input ? "󰍬" : "󰓃";
    }

    function deviceKind(node: var): string {
        const name = (node.name || "").toLowerCase();
        if (name.indexOf("bluez") >= 0)
            return "Bluetooth";
        if (name.indexOf("usb") >= 0)
            return "USB";
        if (name.indexOf("hdmi") >= 0)
            return "HDMI";
        return "Built-in";
    }

    PopupHeader {
        title: "Sound"
        detail: "PipeWire"

        IconButton {
            icon: "󰒓"
            onClicked: {
                PopupManager.close();
                Quickshell.execDetached(["pavucontrol"]);
            }
        }
    }

    SectionHeader { text: "Output" }

    FillSlider {
        width: parent.width
        icon: AudioService.volumeIcon(AudioService.volume, AudioService.muted)
        iconClickable: true
        label: "Volume"
        valueText: AudioService.muted ? "mute" : Math.round(AudioService.volume * 100) + "%"
        value: AudioService.volume
        to: 1.5
        overAt: 1.0
        muted: AudioService.muted
        enabled: AudioService.sinkReady
        onIconClicked: AudioService.toggleMute()
        onMoved: value => AudioService.setVolume(value)
    }

    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: AudioService.outputNodes

            delegate: PopupRow {
                required property var modelData
                readonly property bool isDefault: modelData === AudioService.sink
                width: parent.width
                icon: root.deviceIcon(modelData, false)
                label: AudioService.nodeLabel(modelData)
                sublabel: root.deviceKind(modelData)
                detail: isDefault ? "Default" : ""
                hoverDetail: isDefault ? "" : "Use"
                selected: isDefault
                interactive: !isDefault
                onClicked: AudioService.setDefaultOutput(modelData)
            }
        }
    }

    SectionHeader {
        text: "Input"
        note: AudioService.captureSummary.length > 0 ? "used by " + AudioService.captureSummary : ""
    }

    FillSlider {
        visible: AudioService.sourceReady
        width: parent.width
        icon: AudioService.microphoneMuted ? "󰍭" : "󰍬"
        iconClickable: true
        label: "Microphone"
        valueText: AudioService.microphoneMuted ? "mute" : Math.round(AudioService.microphoneVolume * 100) + "%"
        value: AudioService.microphoneVolume
        to: 1.5
        overAt: 1.0
        muted: AudioService.microphoneMuted
        onIconClicked: AudioService.toggleMicrophoneMute()
        onMoved: value => AudioService.setMicrophoneVolume(value)
    }

    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: AudioService.inputNodes

            delegate: PopupRow {
                required property var modelData
                readonly property bool isDefault: modelData === AudioService.source
                width: parent.width
                icon: root.deviceIcon(modelData, true)
                label: AudioService.nodeLabel(modelData)
                sublabel: root.deviceKind(modelData)
                detail: isDefault ? "Default" : ""
                hoverDetail: isDefault ? "" : "Use"
                selected: isDefault
                interactive: !isDefault
                onClicked: AudioService.setDefaultInput(modelData)
            }
        }
    }

    SectionHeader {
        visible: AudioService.streamNodes.length > 0
        text: "Applications"
        note: AudioService.streamNodes.length + (AudioService.streamNodes.length === 1 ? " stream" : " streams")
    }

    Column {
        visible: AudioService.streamNodes.length > 0
        width: parent.width
        spacing: Settings.gap
        bottomPadding: 2

        Repeater {
            model: AudioService.streamNodes

            delegate: FillSlider {
                required property var modelData
                readonly property bool ready: modelData.ready && modelData.audio !== null
                readonly property bool streamMuted: ready && modelData.audio.muted
                readonly property real streamVolume: ready ? modelData.audio.volume : 0
                width: parent.width
                height: 28
                icon: streamMuted ? "󰖁" : "󰎈"
                iconClickable: true
                label: AudioService.streamLabel(modelData)
                readonly property string mediaName: modelData.properties["media.name"] || ""
                sublabel: mediaName.toLowerCase() === label.toLowerCase() ? "" : mediaName
                valueText: streamMuted ? "mute" : Math.round(streamVolume * 100) + "%"
                value: streamVolume
                to: 1.5
                overAt: 1.0
                muted: streamMuted
                enabled: ready
                onIconClicked: AudioService.toggleNodeMute(modelData)
                onMoved: value => AudioService.setNodeVolume(modelData, value)
            }
        }
    }
}
