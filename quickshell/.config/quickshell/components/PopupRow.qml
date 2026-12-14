import QtQuick
import "../config"

// Device/list row: icon, label with optional sublabel, trailing detail and controls.
// `selected` tints the row green.
Rectangle {
    id: root

    default property alias trailingData: trailing.data
    property string icon: ""
    property string label: ""
    property string sublabel: ""
    property string detail: ""
    // Shown instead of `detail` while hovered (e.g. "Connect").
    property string hoverDetail: ""
    property color iconColor: Theme.grey2
    property bool interactive: false
    property bool selected: false
    property bool dimmed: false
    // Drawn as the top of an expanded block (e.g. a password field below it).
    property bool expanded: false
    property alias hovered: pointer.containsMouse

    signal clicked()
    signal rightClicked()

    implicitWidth: parent ? parent.width : 320
    implicitHeight: Settings.rowHeight
    radius: Theme.radius
    color: {
        if (root.selected)
            return pointer.containsMouse ? Theme.activeFillHover : Theme.activeFill;
        if (root.expanded)
            return Theme.bg1;
        if (!root.interactive)
            return Theme.transparent;
        return pointer.pressed ? Theme.bg2 : pointer.containsMouse ? Theme.bg1 : Theme.transparent;
    }

    Behavior on color {
        ColorAnimation { duration: 100; easing.type: Easing.OutCubic }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.rightClicked();
            else
                root.clicked();
        }
    }

    Icon {
        id: leadingIcon
        visible: root.icon.length > 0
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        text: root.icon
        color: root.dimmed ? Theme.grey0 : root.selected ? Theme.accent : root.iconColor
        font.pixelSize: 17
    }

    Column {
        anchors.left: leadingIcon.visible ? leadingIcon.right : parent.left
        anchors.leftMargin: 10
        anchors.right: trailing.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        StyledText {
            width: parent.width
            text: root.label
            color: root.dimmed ? Theme.grey0 : root.selected ? Theme.fg1 : Theme.fg0
            font.pixelSize: Theme.label
            font.weight: root.selected ? Font.DemiBold : Font.Normal
        }

        StyledText {
            visible: root.sublabel.length > 0
            width: parent.width
            text: root.sublabel
            color: root.selected ? Theme.grey2 : Theme.grey1
            font.pixelSize: Theme.caption
        }
    }

    Row {
        id: trailing
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        StyledText {
            readonly property bool showHover: root.hoverDetail.length > 0 && pointer.containsMouse
            visible: text.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width / 2)
            text: showHover ? root.hoverDetail : root.detail
            color: showHover ? Theme.accent : root.selected ? Theme.grey2 : Theme.grey1
            font.pixelSize: Theme.caption
        }
    }
}
