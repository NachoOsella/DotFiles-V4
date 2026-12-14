pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../config"

// Segmented control: bg1 track, the current option tinted green. `options` is a list of
// { value, label, icon? }.
Rectangle {
    id: root

    property var options: []
    property var current
    property bool small: false

    signal selected(var value)

    implicitWidth: segments.implicitWidth + 4
    implicitHeight: (small ? 20 : 28) + 4
    radius: Theme.radius
    color: Theme.bg1

    RowLayout {
        id: segments
        anchors.fill: parent
        anchors.margins: 2
        spacing: 2

        Repeater {
            model: root.options

            Rectangle {
                id: segment

                required property var modelData
                readonly property bool on: modelData.value === root.current

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: segmentRow.implicitWidth + 16
                radius: 2
                color: on ? Theme.activeFill : segmentPointer.containsMouse ? Theme.bg2 : Theme.transparent

                Row {
                    id: segmentRow
                    anchors.centerIn: parent
                    spacing: 6

                    Icon {
                        visible: (segment.modelData.icon || "").length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData.icon || ""
                        color: segment.on ? Theme.accent : segmentPointer.containsMouse ? Theme.fg0 : Theme.grey2
                        font.pixelSize: 14
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: segment.modelData.label
                        color: segment.on ? Theme.accent : segmentPointer.containsMouse ? Theme.fg0 : Theme.grey2
                        font.pixelSize: root.small ? Theme.caption : Theme.label
                    }
                }

                MouseArea {
                    id: segmentPointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(segment.modelData.value)
                }
            }
        }
    }
}
