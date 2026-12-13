import QtQuick
import "../config"

// Short divider between bar groups, centered instead of running the full height.
Item {
    implicitWidth: 9
    implicitHeight: Settings.barHeight

    Rectangle {
        anchors.centerIn: parent
        width: 1
        height: 14
        color: Theme.border
    }
}
