pragma Singleton

import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: available && adapter.enabled
    readonly property var devices: Bluetooth.devices.values.filter(device => device.paired || device.bonded || device.connected)
    readonly property var connectedDevices: devices.filter(device => device.connected)
    readonly property var pairedDevices: devices.filter(device => !device.connected)
    // Unpaired devices seen while scanning; nameless ones are skipped because they cannot be told apart.
    readonly property var nearbyDevices: Bluetooth.devices.values.filter(device => !device.paired && !device.bonded && !device.connected && (device.name || "").length > 0 && device.name !== device.address)
    readonly property bool discovering: available && adapter.discovering
    readonly property string summary: connectedDevices.length > 0 ? connectedDevices.map(device => device.name || device.deviceName).join(", ") : enabled ? "On" : "Off"

    function toggle(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function toggleDevice(device: var): void {
        if (!device)
            return;
        if (device.connected)
            device.disconnect();
        else
            device.connect();
    }

    function pair(device: var): void {
        if (device && !device.pairing)
            device.pair();
    }

    function forget(device: var): void {
        if (device)
            device.forget();
    }

    function toggleDiscovery(): void {
        if (discovering)
            stopDiscovery();
        else
            startDiscovery();
    }

    function iconFor(device: var): string {
        const icon = device ? device.icon || "" : "";
        if (icon.indexOf("headset") >= 0 || icon.indexOf("headphone") >= 0 || icon.indexOf("audio") >= 0)
            return "󰋋";
        if (icon.indexOf("mouse") >= 0)
            return "󰍽";
        if (icon.indexOf("keyboard") >= 0)
            return "󰌌";
        if (icon.indexOf("phone") >= 0)
            return "󰏲";
        if (icon.indexOf("gaming") >= 0 || icon.indexOf("joystick") >= 0)
            return "󰊗";
        if (icon.indexOf("computer") >= 0)
            return "󰌢";
        return "󰂯";
    }

    function startDiscovery(): void {
        if (adapter && adapter.enabled)
            adapter.discovering = true;
    }

    function stopDiscovery(): void {
        if (adapter && adapter.discovering)
            adapter.discovering = false;
    }
}
