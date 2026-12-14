import QtQuick
import "../config"

// 32x18 switch with a square 12px knob. Green tint when on.
Rectangle {
    id: root

    property bool checked: false
    property bool enabled: true
    // Rows that wrap a switch set this so the whole row's hover lights the knob.
    property bool hot: pointer.containsMouse

    signal toggled()

    implicitWidth: 32
    implicitHeight: 18
    radius: Theme.radius
    color: checked ? Theme.activeFill : Theme.bg3
    border.width: checked ? 1 : 0
    border.color: Qt.rgba(169 / 255, 182 / 255, 101 / 255, 0.3)
    opacity: enabled ? 1 : 0.4

    Behavior on color {
        ColorAnimation { duration: 150 }
    }

    Rectangle {
        y: 3
        x: root.checked ? 17 : 3
        width: 12
        height: 12
        radius: 2
        color: root.checked ? Theme.accent : root.hot ? Theme.grey2 : Theme.grey1

        Behavior on x {
            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
