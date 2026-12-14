import QtQuick
import "../config"

// 30px slider whose fill is the value: green tint with a 2px green leading edge. Yellow above 100%,
// grey when muted. The leading icon is its own button (mute) when `iconClickable` is set.
Rectangle {
    id: root

    property real from: 0
    property real to: 1
    property real value: 0
    // Values above this turn the fill yellow (over-amplification).
    property real overAt: Number.POSITIVE_INFINITY
    property bool muted: false
    property bool enabled: true
    property bool interactive: true
    property bool iconClickable: false
    property string icon: ""
    property string label: ""
    property string sublabel: ""
    property string valueText: ""
    readonly property real ratio: Math.max(0, Math.min(1, (value - from) / Math.max(0.001, to - from)))
    readonly property bool over: !muted && value > overAt
    readonly property color edgeColor: muted ? Theme.grey0 : over ? Theme.warning : Theme.accent
    readonly property color fillColor: muted ? Theme.bg2 : over ? Theme.warnFill : Theme.activeFill

    signal moved(real value)
    signal iconClicked()

    implicitWidth: 200
    implicitHeight: Settings.sliderHeight
    radius: Theme.radius
    color: Theme.bg1
    clip: true
    border.width: root.interactive && (pointer.containsMouse || pointer.pressed) ? 1 : 0
    border.color: Theme.bg3
    opacity: enabled ? 1 : 0.4

    function valueForPosition(position: real): real {
        const positionRatio = Math.max(0, Math.min(1, position / Math.max(1, width)));
        return from + positionRatio * (to - from);
    }

    Rectangle {
        id: fill
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * root.ratio
        color: root.fillColor

        Behavior on width {
            enabled: !pointer.pressed
            NumberAnimation { duration: Settings.animationFast; easing.type: Easing.OutCubic }
        }

        Rectangle {
            visible: root.ratio > 0
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 2
            color: root.edgeColor
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.enabled && root.interactive
        hoverEnabled: true
        cursorShape: enabled ? Qt.SizeHorCursor : Qt.ArrowCursor
        onPressed: mouse => root.moved(root.valueForPosition(mouse.x))
        onPositionChanged: mouse => {
            if (pressed)
                root.moved(root.valueForPosition(mouse.x));
        }
        onWheel: wheel => {
            const step = (root.to - root.from) * 0.05;
            root.moved(Math.max(root.from, Math.min(root.to, root.value + (wheel.angleDelta.y > 0 ? step : -step))));
        }
    }

    Item {
        id: iconBox
        visible: root.icon.length > 0
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: visible ? 32 : 0

        Icon {
            anchors.centerIn: parent
            text: root.icon
            color: root.muted ? Theme.grey1 : root.over ? Theme.warning : iconPointer.containsMouse ? Theme.accent : Theme.fg1
            font.pixelSize: Theme.icon
        }

        MouseArea {
            id: iconPointer
            anchors.fill: parent
            enabled: root.iconClickable && root.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }

    Row {
        anchors.left: iconBox.right
        anchors.leftMargin: iconBox.visible ? 4 : 10
        anchors.right: valueLabel.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        StyledText {
            id: mainLabel
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width)
            text: root.label
            color: Theme.fg0
            font.pixelSize: Theme.label
        }

        StyledText {
            visible: root.sublabel.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, Math.min(implicitWidth, parent.width - mainLabel.width - 6))
            text: root.sublabel
            color: Theme.grey1
            font.pixelSize: Theme.caption
        }
    }

    StyledText {
        id: valueLabel
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.valueText
        color: Theme.grey2
        font.pixelSize: Theme.label
        elide: Text.ElideNone
    }
}
