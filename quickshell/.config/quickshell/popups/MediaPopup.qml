pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Mpris
import "../components"
import "../config"
import "../services"

// Now playing: artwork, seek bar and transport. Volume lives in Sound, not here.
PopupSurface {
    id: root

    popupName: "media"
    readonly property var player: MediaService.player
    readonly property bool canSeek: player !== null && player.canSeek && player.positionSupported && MediaService.length > 0

    PopupHeader {
        title: "Now playing"
        detail: MediaService.playing ? "playing" : "paused"

        Segmented {
            visible: MediaService.players.length > 1
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(220, implicitWidth)
            small: true
            options: MediaService.players.slice(0, 3).map(candidate => ({ value: candidate, label: candidate.identity || candidate.desktopEntry || "Player" }))
            current: MediaService.player
            onSelected: value => MediaService.preferredPlayer = value
        }
    }

    Item {
        width: parent.width
        height: 84

        Rectangle {
            id: artworkFrame
            width: 84
            height: 84
            radius: Theme.radius
            color: MediaService.spotifyPlayer ? Theme.warnFill : Theme.netFill
            clip: true

            Image {
                id: artwork
                anchors.fill: parent
                source: MediaService.artUrl
                asynchronous: true
                cache: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 168
                sourceSize.height: 168
            }

            Icon {
                anchors.centerIn: parent
                visible: artwork.status !== Image.Ready
                text: MediaService.spotifyPlayer ? "󰎈" : "󰖟"
                color: MediaService.spotifyPlayer ? Theme.warning : Theme.blue
                font.pixelSize: 34
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                property real wheelDelta: 0
                onWheel: wheel => {
                    wheelDelta += wheel.angleDelta.y;
                    if (Math.abs(wheelDelta) < 120)
                        return;
                    if (wheelDelta > 0)
                        MediaService.previous();
                    else
                        MediaService.next();
                    wheelDelta = 0;
                }
            }
        }

        Column {
            anchors.left: artworkFrame.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            StyledText {
                width: parent.width
                text: MediaService.title || "Nothing playing"
                color: Theme.fg1
                font.pixelSize: Theme.title
                font.weight: Font.DemiBold
            }

            StyledText {
                width: parent.width
                text: MediaService.artist
                color: Theme.grey2
            }

            StyledText {
                visible: text.length > 0
                width: parent.width
                text: [MediaService.album, MediaService.identity].filter(part => part).join(" · ")
                color: Theme.grey1
                font.pixelSize: Theme.caption
            }
        }
    }

    FillSlider {
        visible: MediaService.length > 0
        width: parent.width
        height: 28
        from: 0
        to: Math.max(1, MediaService.length)
        value: MediaService.position
        label: MediaService.formatTime(MediaService.position)
        valueText: MediaService.formatTime(MediaService.length)
        interactive: root.canSeek
        muted: !MediaService.playing
        onMoved: value => MediaService.seek(value)
    }

    Item {
        width: parent.width
        height: 42

        IconButton {
            anchors.left: parent.left
            anchors.leftMargin: 40
            anchors.verticalCenter: parent.verticalCenter
            visible: root.player !== null && root.player.shuffleSupported
            icon: "󰒟"
            selected: root.player !== null && root.player.shuffle
            onClicked: MediaService.toggleShuffle()
        }

        Row {
            anchors.centerIn: parent
            spacing: 6

            IconButton {
                icon: "󰒮"
                buttonHeight: 40
                iconSize: 20
                enabled: root.player !== null && root.player.canGoPrevious
                onClicked: MediaService.previous()
            }

            IconButton {
                icon: MediaService.playing ? "󰏤" : "󰐊"
                buttonHeight: 40
                iconSize: 20
                selected: true
                enabled: root.player !== null && root.player.canTogglePlaying
                onClicked: MediaService.toggle()
            }

            IconButton {
                icon: "󰒭"
                buttonHeight: 40
                iconSize: 20
                enabled: root.player !== null && root.player.canGoNext
                onClicked: MediaService.next()
            }
        }

        IconButton {
            anchors.right: parent.right
            anchors.rightMargin: 40
            anchors.verticalCenter: parent.verticalCenter
            visible: root.player !== null && root.player.loopSupported
            icon: root.player && root.player.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
            selected: root.player !== null && root.player.loopState !== MprisLoopState.None
            onClicked: MediaService.cycleLoop()
        }
    }

    onShownChanged: {
        if (shown)
            MediaService.syncPosition();
        else
            MediaService.preferredPlayer = null;
    }
}
