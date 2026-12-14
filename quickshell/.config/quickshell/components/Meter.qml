import QtQuick
import "../config"

// Thin horizontal meter on a bg3 track. Turns yellow and red past the thresholds.
Rectangle {
    id: root

    property real value: 0
    property real warnAt: 0.7
    property real critAt: 0.9
    property bool colorByValue: true
    property color barColor: Theme.accent
    readonly property real ratio: Math.max(0, Math.min(1, value))

    implicitWidth: 100
    implicitHeight: 6
    radius: 2
    color: Theme.bg3
    clip: true

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * root.ratio
        radius: 2
        color: !root.colorByValue ? root.barColor : root.ratio >= root.critAt ? Theme.critical : root.ratio >= root.warnAt ? Theme.warning : root.barColor

        Behavior on width {
            NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
        }
    }
}
