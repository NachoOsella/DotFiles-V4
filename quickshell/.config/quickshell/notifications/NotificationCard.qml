pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../components"
import "../config"
import "../services"

// One notification, shared by toasts and the notification center.
Rectangle {
    id: root

    required property var entry
    property bool showAppName: true
    property color baseColor: Theme.raised
    // Remaining display time from 1 to 0. Negative hides the countdown bar.
    property real progress: -1
    readonly property var notification: entry.notification
    readonly property bool critical: notification !== null && notification.urgency === NotificationUrgency.Critical
    readonly property alias hovered: hover.hovered

    readonly property string appIconSource: NotificationService.iconSource(notification)
    readonly property string imageSource: NotificationService.attachedImage(notification)
    readonly property bool imageReady: imageSource.length > 0 && imageProbe.status === Image.Ready
    // Chat apps send the sender's avatar as a small square image. Anything else is a preview.
    readonly property bool imageIsAvatar: {
        if (!imageReady)
            return false;
        const w = imageProbe.implicitWidth;
        const h = imageProbe.implicitHeight;
        return w > 0 && h > 0 && Math.max(w, h) <= 512 && w / h >= 0.8 && w / h <= 1.25;
    }
    readonly property string avatarSource: imageIsAvatar ? imageSource : appIconSource
    readonly property string badgeSource: imageIsAvatar ? appIconSource : ""

    // The "default" action is what clicking the notification does, not a button.
    readonly property var actions: notification ? notification.actions : []
    readonly property var defaultAction: {
        for (const action of actions) {
            if (action.identifier === "default")
                return action;
        }
        return null;
    }
    readonly property var buttonActions: {
        const result = [];
        for (const action of actions) {
            if (action.identifier !== "default" && action.text.length > 0)
                result.push(action);
        }
        return result;
    }

    // Left click on the card body.
    signal activated()

    function invokeDefault(): bool {
        if (!defaultAction)
            return false;
        defaultAction.invoke();
        return true;
    }

    implicitHeight: content.implicitHeight + 24 + (progressBar.visible ? progressBar.height : 0)
    color: {
        const base = hover.hovered ? Theme.bg2 : baseColor;
        return critical ? Qt.tint(base, Qt.rgba(Theme.critical.r, Theme.critical.g, Theme.critical.b, 0.08)) : base;
    }
    border.width: 1
    border.color: critical ? Qt.rgba(Theme.critical.r, Theme.critical.g, Theme.critical.b, 0.45) : Theme.border

    Behavior on color {
        ColorAnimation { duration: Settings.animationFast }
    }

    HoverHandler { id: hover }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Loaded once to read the image's native size.
    Image {
        id: imageProbe
        visible: false
        source: root.imageSource
        asynchronous: false
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: root.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                NotificationService.dismiss(root.notification);
            else
                root.activated();
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 2
        visible: root.critical
        color: Theme.critical
    }

    Item {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        implicitHeight: Math.max(textColumn.implicitHeight, avatar.height)

        Item {
            id: avatar
            anchors.left: parent.left
            anchors.top: parent.top
            width: 40
            height: 40

            // Fallback tile when the notification brings no icon at all.
            Rectangle {
                anchors.fill: parent
                visible: root.avatarSource.length === 0
                color: Theme.bg2

                Icon {
                    anchors.centerIn: parent
                    text: "󰂚"
                    color: root.critical ? Theme.critical : Theme.grey2
                }
            }

            Image {
                // An avatar fills the square; an app icon sits inside it at its natural shape.
                anchors.centerIn: parent
                width: root.imageIsAvatar ? parent.width : 32
                height: width
                visible: root.avatarSource.length > 0
                source: root.avatarSource
                asynchronous: true
                fillMode: root.imageIsAvatar ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                sourceSize.width: 80
                sourceSize.height: 80
                smooth: true
                mipmap: true
            }

            // App icon badge over the avatar, backed by the card color so it reads as a cutout.
            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: -5
                anchors.bottomMargin: -5
                width: 20
                height: 20
                visible: root.badgeSource.length > 0
                color: root.color

                Image {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: root.badgeSource
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 32
                    sourceSize.height: 32
                }
            }
        }

        Column {
            id: textColumn
            anchors.left: avatar.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 3

            Item {
                width: parent.width
                height: Math.max(summaryText.implicitHeight, closeButton.height)

                StyledText {
                    id: summaryText
                    anchors.left: parent.left
                    anchors.right: meta.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.notification.summary || root.notification.appName
                    color: root.critical ? Theme.critical : Theme.fg1
                    font.weight: Font.DemiBold
                }

                Row {
                    id: meta
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (root.showAppName && root.notification.appName.length > 0 ? root.notification.appName + "  ·  " : "")
                            + NotificationService.relativeTime(root.entry.timestamp, clock.date)
                        color: Theme.grey0
                        font.pixelSize: Theme.caption
                    }

                    // Space stays reserved so the time does not jump when the button appears.
                    IconButton {
                        id: closeButton
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: hover.hovered ? 1 : 0
                        enabled: hover.hovered
                        icon: "󰅖"
                        buttonHeight: 20
                        iconSize: Theme.label
                        onClicked: NotificationService.dismiss(root.notification)

                        Behavior on opacity {
                            NumberAnimation { duration: Settings.animationFast }
                        }
                    }
                }
            }

            StyledText {
                visible: root.notification.body.length > 0
                width: parent.width
                text: root.notification.body
                textFormat: Text.StyledText
                color: Theme.grey2
                font.pixelSize: Theme.label
                lineHeight: 1.1
                wrapMode: Text.Wrap
                maximumLineCount: 4
            }

            // Larger or non-square images (screenshots, photos) show as a preview.
            Item {
                visible: root.imageReady && !root.imageIsAvatar
                width: parent.width
                height: visible ? previewImage.height + 6 : 0

                Image {
                    id: previewImage
                    y: 6
                    width: Math.min(parent.width, sourceWidth)
                    height: Math.min(180, width * imageProbe.implicitHeight / Math.max(1, imageProbe.implicitWidth))
                    readonly property real sourceWidth: imageProbe.implicitWidth
                    source: parent.visible ? root.imageSource : ""
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                    horizontalAlignment: Image.AlignLeft
                    sourceSize.height: 360
                }
            }

            Flow {
                id: actionFlow
                visible: root.buttonActions.length > 0
                width: parent.width
                topPadding: 8
                spacing: 6

                Repeater {
                    model: root.buttonActions

                    delegate: Rectangle {
                        id: chip

                        required property var modelData
                        required property int index
                        // The first action is usually the main one (Reply, Open).
                        readonly property bool primary: index === 0

                        width: Math.min(actionFlow.width, chipLabel.implicitWidth + 22)
                        height: 28
                        color: chipMouse.pressed ? Theme.pressed : chipMouse.containsMouse ? Theme.hover : Theme.transparent
                        border.width: 1
                        border.color: primary ? Theme.accent : chipMouse.containsMouse ? Theme.bg4 : Theme.border

                        Behavior on color {
                            ColorAnimation { duration: Settings.animationFast }
                        }

                        StyledText {
                            id: chipLabel
                            anchors.fill: parent
                            anchors.leftMargin: 11
                            anchors.rightMargin: 11
                            horizontalAlignment: Text.AlignHCenter
                            text: chip.modelData.text
                            color: chip.primary ? Theme.accent : Theme.fg0
                            font.pixelSize: Theme.caption + 1
                        }

                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: chip.modelData.invoke()
                        }
                    }
                }
            }
        }
    }

    // Countdown until the toast hides itself.
    Rectangle {
        id: progressBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 1
        height: 2
        visible: root.progress >= 0
        color: Theme.bg3

        Rectangle {
            width: parent.width * Math.max(0, root.progress)
            height: parent.height
            color: root.critical ? Theme.critical : Theme.accent
        }
    }
}
