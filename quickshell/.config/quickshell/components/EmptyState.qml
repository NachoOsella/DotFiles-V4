import QtQuick
import "../config"

Column {
    id: root

    property string icon: ""
    property string title: ""
    property string detail: ""

    width: parent ? parent.width : 300
    topPadding: 18
    bottomPadding: 18
    spacing: 3

    Icon {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.icon
        color: Theme.bg4
        font.pixelSize: 28
        bottomPadding: 6
    }

    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.title
        color: Theme.fg0
        font.weight: Font.DemiBold
    }

    StyledText {
        visible: root.detail.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(implicitWidth, parent.width)
        horizontalAlignment: Text.AlignHCenter
        text: root.detail
        color: Theme.grey1
        font.pixelSize: Theme.caption
    }
}
