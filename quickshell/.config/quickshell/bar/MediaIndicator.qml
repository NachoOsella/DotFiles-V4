import QtQuick
import QtQuick.Layouts
import "../components"
import "../config"
import "../services"

ModuleButton {
    id: root

    required property string screenName
    property real maxWidth: Settings.mediaMaxWidth
    readonly property real textSpace: maxWidth - horizontalPadding * 2 - mediaIcon.width - mediaRow.spacing * 2

    visible: MediaService.available && maxWidth >= 120
    implicitWidth: visible ? Math.min(mediaRow.implicitWidth + horizontalPadding * 2, maxWidth) : 0
    width: implicitWidth
    clip: true
    horizontalPadding: 14
    active: PopupManager.isOpen("media", screenName)

    // MPRIS does not push position updates, so it is polled while something plays.
    property real position: 0
    readonly property real progress: MediaService.player && MediaService.player.lengthSupported && MediaService.player.length > 0
        ? Math.max(0, Math.min(1, position / MediaService.player.length)) : -1

    function syncPosition(): void {
        position = MediaService.player && MediaService.player.positionSupported ? MediaService.player.position : 0;
    }

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible && MediaService.playing
        onTriggered: root.syncPosition()
    }

    Connections {
        target: MediaService.player
        function onPositionChanged(): void { root.syncPosition(); }
        function onTrackChanged(): void { root.syncPosition(); }
    }

    // Thin track under the title; green while playing, grey when paused.
    overlayData: Rectangle {
        visible: root.progress >= 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
        anchors.bottomMargin: 4
        height: 2
        color: Theme.bg3

        Rectangle {
            width: parent.width * Math.max(0, root.progress)
            height: parent.height
            color: MediaService.playing ? Theme.accent : Theme.grey0

            Behavior on width {
                NumberAnimation { duration: 1000; easing.type: Easing.Linear }
            }
        }
    }

    RowLayout {
        id: mediaRow
        spacing: 8

        Icon {
            id: mediaIcon
            text: MediaService.playing ? MediaService.icon : "󰏤"
            color: MediaService.playing ? Theme.accent : Theme.grey0
            font.pixelSize: Theme.barIcon
        }

        StyledText {
            id: titleText
            // The title keeps priority; the artist takes what is left and disappears when it no longer fits.
            Layout.maximumWidth: root.textSpace * (artistText.visible ? 0.6 : 1)
            text: MediaService.title
            color: MediaService.playing ? Theme.fg0 : Theme.grey1
            font.pixelSize: Theme.barText
        }

        StyledText {
            id: artistText
            visible: MediaService.artist.length > 0 && root.textSpace > 260
            Layout.maximumWidth: root.textSpace - titleText.width
            text: MediaService.artist
            color: Theme.grey0
            font.pixelSize: Theme.barText - 1
        }
    }

    onClicked: function(mouse) {
        if (mouse.button === Qt.MiddleButton || mouse.button === Qt.RightButton)
            MediaService.toggle();
        else
            PopupManager.toggle("media", screenName);
    }
    // One track change per wheel notch (120 units), even for high-resolution wheels and touchpads.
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
