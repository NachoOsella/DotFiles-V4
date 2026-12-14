pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../components"
import "../config"
import "../services"

// Summary of everything. Each chevron pushes that area's own menu in place; Back or Esc returns here.
PopupSurface {
    id: root

    popupName: "control"

    function temperatureColor(celsius: real): color {
        return celsius >= 90 ? Theme.critical : celsius >= 75 ? Theme.warning : Theme.accent;
    }

    function loadColor(percentage: real): color {
        return percentage > 90 ? Theme.critical : percentage > 70 ? Theme.warning : Theme.accent;
    }

    PopupHeader {
        title: "Control center"

        IconButton {
            icon: "󰌾"
            onClicked: {
                PopupManager.close();
                Quickshell.execDetached(["loginctl", "lock-session"]);
            }
        }

        IconButton {
            icon: "󰐥"
            onClicked: PopupManager.push("power")
        }
    }

    Grid {
        id: tiles
        width: parent.width
        columns: 2
        columnSpacing: Settings.gap
        rowSpacing: Settings.gap

        readonly property real tileWidth: (width - columnSpacing) / 2

        Toggle {
            width: tiles.tileWidth
            icon: !NetworkService.wifiEnabled ? "󰖪" : NetworkService.wifiConnected ? NetworkService.wifiIcon(NetworkService.signalStrength) : "󰖩"
            label: "Wi-Fi"
            detail: NetworkService.wifiEnabled ? (NetworkService.connected ? NetworkService.connectionLabel : "Not connected") : "Off"
            checked: NetworkService.wifiEnabled
            enabled: NetworkService.wifiAvailable
            hasMenu: true
            onToggled: NetworkService.toggleWifi()
            onMenuRequested: PopupManager.push("network")
        }

        Toggle {
            width: tiles.tileWidth
            icon: !BluetoothService.enabled ? "󰂲" : BluetoothService.connectedDevices.length > 0 ? "󰂱" : "󰂯"
            label: "Bluetooth"
            detail: !BluetoothService.enabled ? "Off" : BluetoothService.connectedDevices.length > 0 ? BluetoothService.connectedDevices.length + " connected" : "On"
            checked: BluetoothService.enabled
            enabled: BluetoothService.available
            hasMenu: true
            onToggled: BluetoothService.toggle()
            onMenuRequested: PopupManager.push("bluetooth")
        }

        Toggle {
            width: tiles.tileWidth
            icon: NotificationService.doNotDisturb ? "󰂛" : "󰂚"
            label: "Do not disturb"
            detail: NotificationService.doNotDisturb ? "On · " + NotificationService.count + " held"
                : NotificationService.count > 0 ? NotificationService.count + " unread" : "Off"
            checked: NotificationService.doNotDisturb
            hasMenu: true
            onToggled: NotificationService.doNotDisturb = !NotificationService.doNotDisturb
            onMenuRequested: PopupManager.push("notifications")
        }

        Toggle {
            width: tiles.tileWidth
            icon: BatteryService.profileMode === "performance" ? "󰓅" : BatteryService.powerProfileName === "Power saver" ? "󰾆" : "󰾅"
            label: "Performance"
            detail: BatteryService.profileMode === "performance" ? "On"
                : BatteryService.profileMode === "auto" ? "Auto · " + (BatteryService.powerProfileName === "Power saver" ? "Saver" : BatteryService.powerProfileName)
                : BatteryService.powerProfileName
            checked: BatteryService.profileMode === "performance"
            enabled: BatteryService.hasPerformanceProfile
            hasMenu: true
            onToggled: BatteryService.profileMode === "performance" ? BatteryService.setAutomaticMode() : BatteryService.setPerformanceMode()
            onMenuRequested: PopupManager.push("energy")
        }

        Toggle {
            width: tiles.tileWidth
            icon: AudioService.microphoneMuted ? "󰍭" : "󰍬"
            label: "Microphone"
            detail: !AudioService.sourceReady ? "None" : AudioService.microphoneMuted ? "Muted"
                : AudioService.captureSummary.length > 0 ? "Live · " + AudioService.captureSummary : "On"
            checked: AudioService.sourceReady && !AudioService.microphoneMuted
            enabled: AudioService.sourceReady
            hasMenu: true
            onToggled: AudioService.toggleMicrophoneMute()
            onMenuRequested: PopupManager.push("sound")
        }

        Toggle {
            width: tiles.tileWidth
            icon: "󰅶"
            label: "Keep awake"
            detail: SessionService.idleInhibited ? "Idle paused" : "Off"
            checked: SessionService.idleInhibited
            onToggled: SessionService.toggleIdleInhibit()
        }
    }

    Row {
        width: parent.width
        spacing: Settings.gap

        FillSlider {
            width: parent.width - soundLink.width - parent.spacing
            icon: AudioService.volumeIcon(AudioService.volume, AudioService.muted)
            iconClickable: true
            label: AudioService.sinkReady ? AudioService.nodeLabel(AudioService.sink) : "No output"
            valueText: AudioService.muted ? "mute" : Math.round(AudioService.volume * 100) + "%"
            value: AudioService.volume
            to: 1.5
            overAt: 1.0
            muted: AudioService.muted
            enabled: AudioService.sinkReady
            onIconClicked: AudioService.toggleMute()
            onMoved: value => AudioService.setVolume(value)
        }

        IconButton {
            id: soundLink
            icon: "󰅂"
            filled: true
            buttonHeight: Settings.sliderHeight
            onClicked: PopupManager.push("sound")
        }
    }

    Row {
        visible: BrightnessService.available
        width: parent.width
        spacing: Settings.gap

        FillSlider {
            width: parent.width - nightButton.width - parent.spacing
            icon: BrightnessService.iconFor(BrightnessService.percentage)
            label: "Display"
            valueText: BrightnessService.percentage + "%"
            value: BrightnessService.percentage
            to: 100
            enabled: !BrightnessService.busy
            onMoved: value => BrightnessService.setBrightness(value)
        }

        IconButton {
            id: nightButton
            icon: "󰖔"
            filled: true
            buttonHeight: Settings.sliderHeight
            selected: SessionService.nightLight
            enabled: SessionService.nightLightAvailable
            onClicked: SessionService.toggleNightLight()
        }
    }

    StyledText {
        visible: BrightnessService.errorMessage.length > 0
        width: parent.width
        text: BrightnessService.errorMessage
        color: Theme.warning
        font.pixelSize: Theme.caption
        wrapMode: Text.Wrap
    }

    MiniPlayer {
        visible: MediaService.available
        width: parent.width
        onOpenRequested: PopupManager.push("media")
    }

    SectionHeader {
        text: "System"
        note: SystemService.uptime
        link: true
        onClicked: PopupManager.push("system")
    }

    Row {
        id: telemetry
        width: parent.width
        spacing: Settings.gap

        readonly property real panelWidth: (width - spacing) / 2

        Panel {
            width: telemetry.panelWidth
            height: Math.max(implicitHeight, memoryPanel.implicitHeight)

            PanelHeading {
                label: "CPU · 60 s"
                value: Math.round(SystemService.cpuPercentage) + "%"
                valueColor: root.loadColor(SystemService.cpuPercentage)
            }

            Sparkline {
                width: parent.width
                height: 38
                values: SystemService.cpuHistory
                autoScale: true
                minimumScale: 44
                samples: SystemService.historyLength
                lineColor: root.loadColor(SystemService.cpuPercentage)
                fillColor: SystemService.cpuPercentage > 90 ? Theme.critFill : SystemService.cpuPercentage > 70 ? Theme.warnFill : Theme.activeFill
            }
        }

        Panel {
            id: memoryPanel
            width: telemetry.panelWidth

            PanelHeading {
                label: "Memory"
                value: SystemService.memoryUsedGiB.toFixed(1) + " / " + SystemService.memoryTotalGiB.toFixed(1) + "G"
            }

            Meter {
                width: parent.width
                value: SystemService.memoryPercentage
            }

            Item {
                width: parent.width
                height: 22

                StyledText {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    text: "Swap " + (SystemService.swapUsedGiB < 0.05 ? "0B" : SystemService.swapUsedGiB.toFixed(1) + "G")
                    color: Theme.grey1
                    font.pixelSize: Theme.caption
                }

                StyledText {
                    visible: SystemService.cpuTemperature > 0
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: "CPU " + Math.round(SystemService.cpuTemperature) + "°"
                    color: root.temperatureColor(SystemService.cpuTemperature)
                    font.pixelSize: Theme.caption
                }
            }
        }
    }

    ProcessTable {
        width: parent.width
        count: 4
        sort: "cpu"
    }

    LinkRow {
        visible: BatteryService.available
        icon: BatteryService.iconFor(BatteryService.percentage)
        iconColor: BatteryService.charging ? Theme.accent : BatteryService.percentage <= 15 ? Theme.critical : BatteryService.percentage <= 30 ? Theme.warning : Theme.grey2
        label: BatteryService.percentage + "%" + (BatteryService.full ? " · Full"
            : BatteryService.timeRemaining > 0 ? " · " + BatteryService.formatDuration(BatteryService.timeRemaining) + (BatteryService.charging ? " to full" : " left")
            : BatteryService.charging ? " · Charging" : "")
        detail: [BatteryService.rate > 0 ? BatteryService.rate.toFixed(1) + " W" : "", BatteryService.powerProfileName].filter(part => part).join(" · ")
        onClicked: PopupManager.push("energy")
    }
}
