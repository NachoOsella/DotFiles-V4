pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../config"
import "../services"

PanelWindow {
    id: root

    required property var screenInfo
    readonly property var monitor: Hyprland.monitorFor(screenInfo)

    screen: screenInfo
    visible: NotificationService.toasts.length > 0 && monitor !== null && monitor.focused
    implicitWidth: 420
    implicitHeight: Math.max(1, toastColumn.implicitHeight)
    color: Theme.transparent
    aboveWindows: true
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    WlrLayershell.namespace: "quickshell:notifications"

    anchors {
        top: true
        right: true
    }
    margins {
        top: Settings.barHeight + 5
        right: 5
    }

    Column {
        id: toastColumn
        width: parent.width
        spacing: 6

        move: Transition {
            NumberAnimation { properties: "y"; duration: Settings.animationNormal; easing.type: Easing.OutCubic }
        }

        Repeater {
            model: NotificationService.toasts

            delegate: NotificationCard {
                id: toast

                required property var modelData
                // Critical notifications stay until handled unless the app sets its own timeout.
                readonly property int timeout: notification.expireTimeout > 0
                    ? Math.min(Settings.notificationMaxTimeout, Math.max(Settings.notificationMinTimeout, notification.expireTimeout))
                    : critical ? 0 : Settings.notificationTimeout
                property real remaining: 1
                property bool closing: false

                function close(): void {
                    if (closing)
                        return;
                    closing = true;
                    countdown.stop();
                    exit.start();
                }

                width: toastColumn.width
                entry: modelData
                baseColor: Theme.surface
                framed: true
                progress: timeout > 0 ? remaining : -1

                opacity: 0
                transform: Translate { id: slide; x: 24 }
                Component.onCompleted: entrance.start()

                // Clicking runs the app's default action (Discord opens the chat), then the toast leaves.
                onActivated: {
                    toast.invokeDefault();
                    toast.close();
                }

                ParallelAnimation {
                    id: entrance
                    NumberAnimation { target: toast; property: "opacity"; to: 1; duration: Settings.animationNormal; easing.type: Easing.OutCubic }
                    NumberAnimation { target: slide; property: "x"; to: 0; duration: Settings.animationNormal; easing.type: Easing.OutCubic }
                }

                SequentialAnimation {
                    id: exit
                    ParallelAnimation {
                        NumberAnimation { target: toast; property: "opacity"; to: 0; duration: Settings.animationNormal; easing.type: Easing.InCubic }
                        NumberAnimation { target: slide; property: "x"; to: 32; duration: Settings.animationNormal; easing.type: Easing.InCubic }
                    }
                    ScriptAction { script: NotificationService.hideToast(toast.notification) }
                }

                // Pauses while hovered so a toast is never pulled away mid-read.
                NumberAnimation {
                    id: countdown
                    target: toast
                    property: "remaining"
                    from: 1
                    to: 0
                    duration: toast.timeout
                    running: toast.timeout > 0
                    paused: running && toast.hovered
                    onFinished: toast.close()
                }
            }
        }
    }
}
