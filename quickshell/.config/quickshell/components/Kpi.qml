import QtQuick
import "../config"

// Small bg1 stat: caption over value.
Rectangle {
    id: root

    property string label: ""
    property string value: ""
    property color valueColor: Theme.fg1

    implicitHeight: 42
    radius: Theme.radius
    color: Theme.bg1

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        StyledText {
            width: parent.width
            text: root.label
            color: Theme.grey1
            font.pixelSize: Theme.caption
        }

        StyledText {
            width: parent.width
            text: root.value
            color: root.valueColor
            font.pixelSize: Theme.label
            font.weight: Font.DemiBold
        }
    }
}
