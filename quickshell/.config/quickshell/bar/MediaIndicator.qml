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
    horizontalPadding: 12
    active: PopupManager.isRoot("media", screenName)

    readonly property real progress: MediaService.progress

    // The chip itself is the progress bar: green tint while playing, bg3 when paused, bg1 for the rest.
    overlayData: [
        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.bg1
        },
        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * Math.max(0, root.progress)
            radius: Theme.radius
            color: MediaService.playing ? Theme.activeFill : Theme.bg3

            Behavior on width {
                NumberAnimation { duration: 1000; easing.type: Easing.Linear }
            }
        },
        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.transparent
            border.width: 1
            border.color: root.active ? Theme.accent : root.hovered ? Theme.bg4 : Theme.transparent
        }
    ]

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
            color: Theme.grey1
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
