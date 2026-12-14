import QtQuick
import "../components"
import "../config"
import "../services"

// Bluetooth device row with a small battery meter that gives way to the hover action.
PopupRow {
    id: deviceRow

    required property var modelData
    readonly property bool hasBattery: modelData.batteryAvailable
    readonly property int level: Math.round(modelData.battery * 100)

    width: parent ? parent.width : 300
    icon: BluetoothService.iconFor(modelData)
    label: modelData.name || modelData.deviceName
    interactive: true

    Meter {
        visible: deviceRow.hasBattery && !deviceRow.hovered
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 5
        value: deviceRow.level / 100
        // Battery: low is bad, so the scale is inverted.
        colorByValue: false
        barColor: deviceRow.level <= 15 ? Theme.critical : deviceRow.level <= 30 ? Theme.warning : Theme.accent
    }
}
