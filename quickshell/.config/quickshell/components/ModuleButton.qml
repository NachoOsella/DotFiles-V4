import QtQuick
import QtQuick.Layouts
import "../config"

// Bar module drawn as a 22px chip. An open popup tints it green; `tone` tints it for warnings.
Item {
    id: root

    default property alias contentData: content.data
    // Items drawn over the chip, behind the content row (progress fills, badges).
    property alias overlayData: overlay.data
    property int horizontalPadding: 8
    property bool interactive: true
    property bool active: false
    // "", "warn" or "crit".
    property string tone: ""
    property alias hovered: pointer.containsMouse
    property alias pressed: pointer.pressed
    property alias acceptedButtons: pointer.acceptedButtons
    property alias chip: chip
    // Extra hit area past the chip, for modules at the screen edges.
    property int extendLeft: 0
    property int extendRight: 0
    readonly property real contentWidth: content.implicitWidth
    // Colour for icons and text inside the chip, matching its state.
    readonly property color accentColor: active ? Theme.accent : tone === "crit" ? Theme.critical : tone === "warn" ? Theme.warning : Theme.fg0
    readonly property color textColor: active ? Theme.fg1 : tone === "crit" ? Theme.critical : tone === "warn" ? Theme.warning : Theme.fg0

    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitWidth: contentWidth + horizontalPadding * 2
    implicitHeight: Settings.barHeight

    Rectangle {
        id: chip
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Settings.chipHeight
        radius: Theme.radius
        clip: true
        color: {
            if (root.active)
                return pointer.containsMouse ? Theme.activeFillHover : Theme.activeFill;
            if (root.tone === "crit")
                return Theme.critFill;
            if (root.tone === "warn")
                return Theme.warnFill;
            if (!root.interactive)
                return Theme.transparent;
            return pointer.pressed ? Theme.pressed : pointer.containsMouse ? Theme.hover : Theme.transparent;
        }

        Behavior on color {
            ColorAnimation { duration: Settings.animationFast; easing.type: Easing.OutCubic }
        }

        Item {
            id: overlay
            anchors.fill: parent
        }
    }

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: 6
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        anchors.leftMargin: -root.extendLeft
        anchors.rightMargin: -root.extendRight
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => root.clicked(mouse)
        onWheel: wheel => root.wheel(wheel)
    }
}
