import QtQuick
import "../config"

// Small square or labelled button. `selected` tints it green; `filled` gives it a bg1 base.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property color foreground: Theme.grey2
    property bool enabled: true
    property bool selected: false
    property bool filled: false
    property bool bordered: false
    property int buttonHeight: 28
    property int horizontalPadding: 10
    property int iconSize: Theme.icon
    property int labelSize: Theme.label

    signal clicked()

    implicitWidth: label.length > 0 ? row.implicitWidth + horizontalPadding * 2 : buttonHeight
    implicitHeight: buttonHeight
    radius: Theme.radius
    color: {
        if (!enabled)
            return filled ? Theme.bg1 : Theme.transparent;
        if (selected)
            return pointer.containsMouse ? Theme.activeFillHover : Theme.activeFill;
        if (pointer.pressed)
            return Theme.pressed;
        if (pointer.containsMouse)
            return Theme.hover;
        return filled ? Theme.bg1 : Theme.transparent;
    }
    border.width: bordered ? 1 : 0
    border.color: Theme.border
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
            color: root.selected ? Theme.accent : pointer.containsMouse ? Theme.fg1 : root.foreground
            font.pixelSize: root.iconSize
        }

        StyledText {
            visible: root.label.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.selected ? Theme.accent : pointer.containsMouse ? Theme.fg1 : root.foreground
            font.pixelSize: root.labelSize
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}
