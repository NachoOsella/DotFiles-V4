import QtQuick
import "../components"
import "../config"
import "../services"

// 44px now-playing strip. Its background is the progress bar, like the bar chip.
Rectangle {
    id: root

    signal openRequested()

    implicitHeight: 44
    radius: Theme.radius
    color: Theme.bg1
    clip: true

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * Math.max(0, MediaService.progress)
        radius: Theme.radius
        color: MediaService.playing ? Theme.activeFill : Theme.bg2

        Behavior on width {
            NumberAnimation { duration: 1000; easing.type: Easing.Linear }
        }
    }

    Rectangle {
        id: art
        width: 44
        height: 44
        radius: Theme.radius
        color: Theme.warnFill
        clip: true

        Image {
            id: artwork
            anchors.fill: parent
            source: MediaService.artUrl
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 88
            sourceSize.height: 88
        }

        Icon {
            anchors.centerIn: parent
            visible: artwork.status !== Image.Ready
            text: MediaService.icon
            color: Theme.warning
            font.pixelSize: 20
        }
    }

    Column {
        anchors.left: art.right
        anchors.leftMargin: 8
        anchors.right: controls.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter

        StyledText {
            width: parent.width
            text: MediaService.title
            color: Theme.fg1
            font.pixelSize: Theme.label
            font.weight: Font.DemiBold
        }

        StyledText {
            width: parent.width
            text: [MediaService.artist, MediaService.identity].filter(part => part).join(" · ")
            color: Theme.grey2
            font.pixelSize: Theme.caption
        }
    }

    MouseArea {
        anchors.left: parent.left
        anchors.right: controls.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        cursorShape: Qt.PointingHandCursor
        onClicked: root.openRequested()
    }

    Row {
        id: controls
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        IconButton {
            icon: "󰒮"
            enabled: MediaService.player !== null && MediaService.player.canGoPrevious
            onClicked: MediaService.previous()
        }

        IconButton {
            icon: MediaService.playing ? "󰏤" : "󰐊"
            foreground: Theme.fg1
            onClicked: MediaService.toggle()
        }

        IconButton {
            icon: "󰒭"
            enabled: MediaService.player !== null && MediaService.player.canGoNext
            onClicked: MediaService.next()
        }
    }
}
