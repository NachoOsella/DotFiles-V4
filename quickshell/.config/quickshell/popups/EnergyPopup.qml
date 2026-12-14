pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.UPower
import "../components"
import "../config"
import "../services"

// Battery, power profile, brightness and idle.
PopupSurface {
    id: root

    popupName: "energy"

    readonly property var profiles: [
        { value: "auto", label: "Auto" },
        { value: "saver", label: "Saver" },
        { value: "balanced", label: "Balanced" },
        { value: "performance", label: "Performance" }
    ]
    readonly property string profileCaption: ({
        auto: "On battery it runs Power saver, on AC Balanced. Now: " + BatteryService.powerProfileName + ".",
        saver: "Power saver until you change it, even on AC.",
        balanced: "Balanced until you change it, even on battery.",
        performance: "Full clocks. The battery drains noticeably faster."
    })[BatteryService.profileMode] || ""

    PopupHeader {
        title: "Energy"
        detail: BatteryService.plugged ? "On AC" : "On battery"
    }

    Item {
        visible: BatteryService.available
        width: parent.width
        height: 40

        Row {
            id: bigNumber
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            StyledText {
                text: BatteryService.percentage
                color: Theme.fg1
                font.pixelSize: 34
                font.weight: Font.Bold
            }

            StyledText {
                anchors.baseline: parent.children[0].baseline
                text: "%"
                color: Theme.grey1
                font.pixelSize: 16
            }
        }

        Column {
            anchors.left: bigNumber.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                width: parent.width
                text: BatteryService.full ? "Fully charged"
                    : BatteryService.timeRemaining > 0 ? BatteryService.formatDuration(BatteryService.timeRemaining) + (BatteryService.charging ? " to full" : " left")
                    : BatteryService.charging ? "Charging" : BatteryService.plugged ? "Plugged in" : "Estimating time left"
                color: Theme.fg1
                font.weight: Font.DemiBold
            }

            StyledText {
                width: parent.width
                text: BatteryService.rate > 0 ? (BatteryService.charging ? "Charging at " : "Discharging at ") + BatteryService.rate.toFixed(1) + " W"
                    : BatteryService.energy > 0 ? BatteryService.energy.toFixed(1) + " of " + BatteryService.energyCapacity.toFixed(1) + " Wh" : ""
                color: Theme.grey1
                font.pixelSize: Theme.caption
            }
        }
    }

    Meter {
        visible: BatteryService.available
        width: parent.width
        height: 10
        value: BatteryService.percentage / 100
        colorByValue: false
        barColor: BatteryService.charging ? Theme.accent : BatteryService.percentage <= 15 ? Theme.critical : BatteryService.percentage <= 30 ? Theme.warning : Theme.accent
    }

    Row {
        id: kpis
        visible: BatteryService.available
        width: parent.width
        spacing: Settings.gap

        readonly property real cellWidth: (width - spacing * 3) / 4

        Kpi {
            width: kpis.cellWidth
            label: "Health"
            value: BatteryService.health >= 0 ? BatteryService.health + "%" : "—"
        }

        Kpi {
            width: kpis.cellWidth
            label: "Energy"
            value: BatteryService.energy > 0 ? BatteryService.energy.toFixed(1) + " Wh" : "—"
        }

        Kpi {
            width: kpis.cellWidth
            label: "Capacity"
            value: BatteryService.energyCapacity > 0 ? BatteryService.energyCapacity.toFixed(1) + " Wh" : "—"
        }

        Kpi {
            width: kpis.cellWidth
            label: "Rate"
            value: BatteryService.rate > 0 ? BatteryService.rate.toFixed(1) + " W" : "—"
        }
    }

    SectionHeader { text: "Power profile" }

    Segmented {
        width: parent.width
        options: BatteryService.hasPerformanceProfile ? root.profiles : root.profiles.slice(0, 3)
        current: BatteryService.profileMode
        onSelected: value => BatteryService.setProfileMode(value)
    }

    StyledText {
        width: parent.width
        text: root.profileCaption
        color: Theme.grey1
        font.pixelSize: Theme.caption
        wrapMode: Text.Wrap
    }

    SectionHeader { text: "Screen and idle" }

    FillSlider {
        visible: BrightnessService.available
        width: parent.width
        icon: BrightnessService.iconFor(BrightnessService.percentage)
        label: "Brightness"
        valueText: BrightnessService.percentage + "%"
        value: BrightnessService.percentage
        to: 100
        enabled: !BrightnessService.busy
        onMoved: value => BrightnessService.setBrightness(value)
    }

    PopupRow {
        width: parent.width
        icon: "󰅶"
        label: "Keep awake"
        sublabel: SessionService.idleInhibited ? "hypridle paused until you turn it off" : "Lock 10 min · screen off 20 · sleep 90"
        interactive: true
        selected: SessionService.idleInhibited
        onClicked: SessionService.toggleIdleInhibit()

        Switch {
            anchors.verticalCenter: parent.verticalCenter
            checked: SessionService.idleInhibited
            onToggled: SessionService.toggleIdleInhibit()
        }
    }

    SectionHeader {
        visible: BatteryService.peripherals.length > 0
        text: "Devices"
        note: "UPower"
    }

    Column {
        visible: BatteryService.peripherals.length > 0
        width: parent.width
        spacing: 2

        Repeater {
            model: BatteryService.peripherals

            delegate: PopupRow {
                id: peripheral

                required property var modelData
                readonly property int level: Math.round(modelData.percentage * 100)

                width: parent.width
                icon: modelData.type === UPowerDeviceType.Mouse ? "󰍽" : modelData.type === UPowerDeviceType.Keyboard ? "󰌌"
                    : modelData.type === UPowerDeviceType.Headset || modelData.type === UPowerDeviceType.Headphones ? "󰋋" : "󰂄"
                label: modelData.model || "Device"
                sublabel: level <= 30 ? "Low battery" : "Bluetooth"
                detail: level + "%"

                Meter {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 5
                    value: peripheral.level / 100
                    colorByValue: false
                    barColor: peripheral.level <= 15 ? Theme.critical : peripheral.level <= 30 ? Theme.warning : Theme.accent
                }
            }
        }
    }

    LinkRow {
        icon: "󰐥"
        label: "Session"
        detail: "Lock, sleep, reboot"
        onClicked: PopupManager.push("power")
    }
}
