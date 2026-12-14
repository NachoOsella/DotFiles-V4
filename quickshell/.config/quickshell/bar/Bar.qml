import QtQuick
import Quickshell
import Quickshell.Wayland
import "../components"
import "../config"
import "../popups"
import "../services"

PanelWindow {
    id: root

    readonly property string screenName: screen.name
    readonly property int groupGap: 16
    // Widest centered module that still clears both side groups; shrinks as the logical width drops at higher scales.
    readonly property real centerSpace: Math.max(0, 2 * Math.min(width / 2 - leftFixed.width - Settings.barPadding - groupGap, rightModules.x - width / 2 - groupGap))

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Settings.barHeight
    exclusiveZone: Settings.barHeight
    aboveWindows: true
    focusable: false
    color: Theme.transparent
    WlrLayershell.namespace: "quickshell:bar"

    Rectangle {
        anchors.fill: parent
        color: Theme.barBackground

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.border
        }
    }

    Row {
        id: leftFixed
        anchors.left: parent.left
        anchors.leftMargin: Settings.barPadding
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Workspaces { }
    }

    // Anchor for popups opened from shortcuts rather than from a bar module.
    Item {
        id: centerAnchor
        anchors.horizontalCenter: parent.horizontalCenter
        width: 1
        height: parent.height
    }

    MediaIndicator {
        id: mediaIndicator
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        screenName: root.screenName
        maxWidth: Math.min(Settings.mediaMaxWidth, root.centerSpace)
    }

    Row {
        id: rightModules
        anchors.right: parent.right
        anchors.rightMargin: Settings.barPadding
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: 2

        StatusIndicators { screenName: root.screenName }
        Tray { barWindow: root }
        BarSeparator { }
        BluetoothIndicator { id: bluetoothIndicator; screenName: root.screenName }
        NetworkIndicator { id: networkIndicator; screenName: root.screenName }
        AudioIndicator { id: audioIndicator; screenName: root.screenName }
        MemoryIndicator { id: memoryIndicator; screenName: root.screenName }
        BatteryIndicator { id: batteryIndicator; screenName: root.screenName }
        BarSeparator { }
        NotificationIndicator { id: notificationIndicator; screenName: root.screenName }
        Clock { id: clockIndicator; screenName: root.screenName }
        ControlCenterButton { id: controlIndicator; screenName: root.screenName }
        PowerButton { id: powerIndicator; screenName: root.screenName }
    }

    // Every menu can be pushed from the control center; while pushed it stays under the control chip.
    ControlCenter { anchorItem: controlIndicator; screenName: root.screenName }
    MediaPopup { anchorItem: mediaIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    AudioPopup { anchorItem: audioIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    NetworkPopup { anchorItem: networkIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    BluetoothPopup { anchorItem: bluetoothIndicator.visible ? bluetoothIndicator : controlIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    EnergyPopup { anchorItem: batteryIndicator.visible ? batteryIndicator : controlIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    SystemPopup { anchorItem: memoryIndicator.visible ? memoryIndicator : controlIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    CalendarPopup { anchorItem: clockIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    NotificationCenter { anchorItem: notificationIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    PowerMenu { anchorItem: powerIndicator; drillAnchor: controlIndicator; screenName: root.screenName }
    ClipboardPopup { anchorItem: centerAnchor; screenName: root.screenName }
    CalculatorPopup { anchorItem: centerAnchor; screenName: root.screenName }
}
