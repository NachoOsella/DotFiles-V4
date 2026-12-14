import QtQuick
import "../config"

// bg1 block with 8/10 padding, used for telemetry and grouped content.
Rectangle {
    id: root

    default property alias contentData: body.data
    property int padding: 10
    property alias spacing: body.spacing

    implicitHeight: body.implicitHeight + 16
    radius: Theme.radius
    color: Theme.bg1

    Column {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.topMargin: 8
        spacing: 6
    }
}
