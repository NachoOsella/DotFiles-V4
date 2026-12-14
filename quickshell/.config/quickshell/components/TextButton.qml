import QtQuick
import "../config"

// 26px text button. `tone`: "" (bg2), "primary" (green tint), "warn", "crit".
Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property string tone: ""
    property bool enabled: true
    property color baseColor: tone === "primary" ? Theme.activeFill : tone === "warn" ? Theme.warnFill : tone === "crit" ? Theme.critFill : Theme.bg2
    readonly property color textColor: tone === "primary" ? Theme.accent : tone === "warn" ? Theme.warning : tone === "crit" ? Theme.critical : Theme.fg0

    signal clicked()

    implicitWidth: row.implicitWidth + 20
    implicitHeight: 26
    radius: Theme.radius
    color: pointer.pressed ? Theme.bg4 : pointer.containsMouse ? (tone === "primary" ? Theme.activeFillHover : Qt.lighter(baseColor, 1.25)) : baseColor
    opacity: enabled ? 1 : 0.4

    Behavior on color {
        ColorAnimation { duration: Settings.animationFast; easing.type: Easing.OutCubic }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Icon {
            visible: root.icon.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: root.textColor
            font.pixelSize: Theme.label
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.textColor
            font.pixelSize: Theme.label
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
