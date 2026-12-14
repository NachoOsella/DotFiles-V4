pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../components"
import "../config"
import "../services"

PopupSurface {
    id: root

    popupName: "power"
    needsKeyboardFocus: true
    property string confirmationAction: ""
    hasPendingAction: confirmationAction.length > 0
    onCancelRequested: confirmationAction = ""

    readonly property var actions: [
        { key: "lock", icon: "󰌾", label: "Lock", shortcut: "L" },
        { key: "suspend", icon: "󰤄", label: "Sleep", shortcut: "S" },
        { key: "logout", icon: "󰍃", label: "Log out", shortcut: "E" },
        { key: "reboot", icon: "󰜉", label: "Reboot", shortcut: "R" },
        { key: "poweroff", icon: "󰐥", label: "Off", shortcut: "P" }
    ]

    function requestAction(action: string): void {
        if ((action === "reboot" || action === "poweroff") && confirmationAction !== action) {
            confirmationAction = action;
            return;
        }
        executeAction(action);
    }

    function executeAction(action: string): void {
        PopupManager.close();
        confirmationAction = "";
        const commands = {
            lock: ["loginctl", "lock-session"],
            suspend: ["systemctl", "suspend"],
            logout: ["hyprctl", "dispatch", "hl.dsp.exit()"],
            reboot: ["systemctl", "reboot"],
            poweroff: ["systemctl", "poweroff"]
        };
        Quickshell.execDetached(commands[action]);
    }

    PopupHeader {
        title: "Session"
        detail: SystemService.uptime
    }

    Row {
        id: actionRow
        width: parent.width
        spacing: 6

        Repeater {
            model: root.actions

            delegate: Rectangle {
                id: action

                required property var modelData
                readonly property bool destructive: modelData.key === "reboot" || modelData.key === "poweroff"
                readonly property bool confirming: root.confirmationAction === modelData.key

                // Reboot asks in yellow, power off in red.
                readonly property color confirmColor: modelData.key === "poweroff" ? Theme.critical : Theme.warning

                width: (actionRow.width - actionRow.spacing * 4) / 5
                height: 72
                radius: Theme.radius
                color: confirming ? (modelData.key === "poweroff" ? Theme.critFill : Theme.warnFill)
                    : pointer.pressed ? Theme.bg3 : pointer.containsMouse ? Theme.bg2 : Theme.bg1

                StyledText {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 5
                    text: action.confirming ? action.modelData.shortcut + " again" : action.modelData.shortcut
                    color: action.confirming ? action.confirmColor : Theme.grey0
                    font.pixelSize: Theme.caption
                }

                Column {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 4
                    spacing: 6

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: action.modelData.icon
                        color: action.confirming ? action.confirmColor : action.destructive && pointer.containsMouse ? action.confirmColor : Theme.fg0
                        font.pixelSize: Theme.iconLarge
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: action.modelData.label
                        color: action.confirming ? action.confirmColor : Theme.grey2
                        font.pixelSize: Theme.caption
                    }
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.requestAction(action.modelData.key)
                }
            }
        }
    }

    StyledText {
        width: parent.width
        text: root.confirmationAction.length > 0 ? "Press it again to confirm. Esc cancels." : "Reboot and Off ask twice. Hypridle locks after 10 min."
        color: root.confirmationAction === "poweroff" ? Theme.critical : root.confirmationAction === "reboot" ? Theme.warning : Theme.grey1
        font.pixelSize: Theme.caption
    }

    Repeater {
        model: root.actions

        delegate: Item {
            required property var modelData

            Shortcut {
                sequence: modelData.shortcut
                enabled: root.shown
                context: Qt.WindowShortcut
                onActivated: root.requestAction(modelData.key)
            }
        }
    }

    onShownChanged: confirmationAction = ""
}
