pragma ComponentBehavior: Bound

import QtQuick
import "../components"
import "../config"
import "../notifications"
import "../services"

PopupSurface {
    id: root

    popupName: "notifications"

    PopupHeader {
        title: "Notifications"
        detail: NotificationService.count > 0 ? NotificationService.count + " unread" : ""

        TextButton {
            visible: NotificationService.count > 0
            anchors.verticalCenter: parent.verticalCenter
            label: "Clear all"
            onClicked: NotificationService.clearAll()
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 4
            text: "DND"
            color: Theme.grey1
            font.pixelSize: Theme.caption
        }

        Item {
            width: 42
            height: 28

            Switch {
                anchors.centerIn: parent
                checked: NotificationService.doNotDisturb
                onToggled: NotificationService.doNotDisturb = !NotificationService.doNotDisturb
            }
        }
    }

    EmptyState {
        visible: NotificationService.count === 0
        icon: NotificationService.doNotDisturb ? "󰂛" : "󰂚"
        title: "All caught up"
        detail: NotificationService.doNotDisturb ? "Do not disturb is on. New notifications wait here." : "New notifications show up here."
    }

    Flickable {
        visible: NotificationService.count > 0
        width: parent.width
        height: Math.min(560, groupColumn.implicitHeight + 2)
        contentWidth: width
        contentHeight: groupColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: groupColumn
            width: parent.width
            spacing: 8

            Repeater {
                model: NotificationService.groups

                delegate: Column {
                    id: group

                    required property var modelData
                    width: groupColumn.width
                    spacing: 6

                    SectionHeader {
                        width: parent.width
                        text: group.modelData.appName
                        note: String(group.modelData.entries.length)

                        IconButton {
                            anchors.verticalCenter: parent.verticalCenter
                            icon: "󰅖"
                            buttonHeight: 22
                            iconSize: 13
                            onClicked: NotificationService.dismissGroup(group.modelData.appName)
                        }
                    }

                    Repeater {
                        model: group.modelData.entries

                        delegate: NotificationCard {
                            required property var modelData
                            width: group.width
                            entry: modelData
                            showAppName: false
                            onActivated: {
                                if (invokeDefault())
                                    PopupManager.close();
                            }
                        }
                    }
                }
            }
        }
    }
}
