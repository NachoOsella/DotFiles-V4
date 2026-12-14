import QtQuick
import "../components"
import "../config"

// Caption on the left, bold value on the right, for telemetry panels.
Item {
    id: root

    property string label: ""
    property string value: ""
    property color valueColor: Theme.fg1

    width: parent ? parent.width : 200
    height: 18

    StyledText {
        anchors.left: parent.left
        anchors.right: valueText.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.grey1
        font.pixelSize: Theme.caption
    }

    StyledText {
        id: valueText
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        color: root.valueColor
        font.pixelSize: Theme.label
        font.weight: Font.DemiBold
        elide: Text.ElideNone
    }
}
