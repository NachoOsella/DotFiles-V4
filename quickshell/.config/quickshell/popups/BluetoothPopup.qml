pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import "../components"
import "../config"
import "../services"

PopupSurface {
    id: root

    popupName: "bluetooth"

    PopupHeader {
        title: "Bluetooth"
        detail: !BluetoothService.available ? "unavailable" : !BluetoothService.enabled ? "off"
            : (BluetoothService.adapter.name || "adapter") + (BluetoothService.adapter.discoverable ? " · visible" : "")

        IconButton {
            visible: BluetoothService.enabled
            icon: "󰑓"
            selected: BluetoothService.discovering
            onClicked: BluetoothService.toggleDiscovery()
        }

        Item {
            width: 42
            height: 28

            Switch {
                anchors.centerIn: parent
                checked: BluetoothService.enabled
                enabled: BluetoothService.available
                onToggled: BluetoothService.toggle()
            }
        }
    }

    EmptyState {
        visible: !BluetoothService.enabled
        icon: "󰂲"
        title: BluetoothService.available ? "Bluetooth is off" : "Bluetooth unavailable"
        detail: BluetoothService.available ? "Paired devices reconnect when you turn it on." : "No adapter found."
    }

    SectionHeader {
        visible: BluetoothService.enabled
        text: "Connected"
        note: String(BluetoothService.connectedDevices.length)
    }

    StyledText {
        visible: BluetoothService.enabled && BluetoothService.connectedDevices.length === 0
        width: parent.width
        text: "No devices connected."
        color: Theme.grey1
        font.pixelSize: Theme.caption
    }

    Column {
        visible: BluetoothService.enabled
        width: parent.width
        spacing: 2

        Repeater {
            model: BluetoothService.enabled ? BluetoothService.connectedDevices : []

            delegate: BluetoothDeviceRow {
                selected: true
                sublabel: "Connected"
                detail: hasBattery ? level + "%" : ""
                hoverDetail: "Disconnect"
                onClicked: BluetoothService.toggleDevice(modelData)
            }
        }
    }

    SectionHeader {
        visible: BluetoothService.enabled && BluetoothService.pairedDevices.length > 0
        text: "Paired"
    }

    Column {
        visible: BluetoothService.enabled
        width: parent.width
        spacing: 2

        Repeater {
            model: BluetoothService.enabled ? BluetoothService.pairedDevices : []

            delegate: BluetoothDeviceRow {
                sublabel: modelData.state === BluetoothDeviceState.Connecting ? "Connecting…" : "Paired"
                hoverDetail: "Connect"
                onClicked: BluetoothService.toggleDevice(modelData)
                onRightClicked: BluetoothService.forget(modelData)
            }
        }
    }

    SectionHeader {
        visible: BluetoothService.enabled && (BluetoothService.discovering || BluetoothService.nearbyDevices.length > 0)
        text: "Nearby"
        note: BluetoothService.discovering ? "Searching…" : ""
    }

    Column {
        visible: BluetoothService.enabled
        width: parent.width
        spacing: 2

        Repeater {
            model: BluetoothService.enabled ? BluetoothService.nearbyDevices.slice(0, 6) : []

            delegate: BluetoothDeviceRow {
                sublabel: modelData.pairing ? "Pairing…" : "Not paired"
                hoverDetail: "Pair"
                onClicked: BluetoothService.pair(modelData)
            }
        }
    }

    onShownChanged: {
        if (!shown)
            BluetoothService.stopDiscovery();
    }
}
