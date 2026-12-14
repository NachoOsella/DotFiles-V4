pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../components"
import "../config"
import "../services"

PopupSurface {
    id: root

    popupName: "calendar"
    surfaceWidth: 380
    property int monthOffset: 0
    readonly property date today: clock.date
    readonly property date displayedMonth: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    readonly property int firstDay: (displayedMonth.getDay() + 6) % 7
    readonly property int daysInMonth: new Date(displayedMonth.getFullYear(), displayedMonth.getMonth() + 1, 0).getDate()
    readonly property int weekRows: Math.ceil((firstDay + daysInMonth) / 7)
    readonly property var weekdayNames: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    function isoWeek(day: date): int {
        const target = new Date(day.getFullYear(), day.getMonth(), day.getDate());
        target.setDate(target.getDate() + 3 - (target.getDay() + 6) % 7);
        const firstThursday = new Date(target.getFullYear(), 0, 4);
        return 1 + Math.round(((target - firstThursday) / 86400000 - 3 + (firstThursday.getDay() + 6) % 7) / 7);
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    PopupHeader {
        title: Qt.formatDate(root.displayedMonth, "MMMM yyyy")
        detail: "week " + root.isoWeek(root.today)

        TextButton {
            visible: root.monthOffset !== 0
            anchors.verticalCenter: parent.verticalCenter
            label: "Today"
            onClicked: root.monthOffset = 0
        }

        IconButton {
            icon: "󰅁"
            onClicked: root.monthOffset--
        }

        IconButton {
            icon: "󰅂"
            onClicked: root.monthOffset++
        }
    }

    Item {
        width: parent.width
        height: 32

        StyledText {
            id: timeText
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatTime(root.today, "HH:mm")
            color: Theme.fg1
            font.pixelSize: 28
            font.weight: Font.Bold
        }

        StyledText {
            anchors.left: timeText.right
            anchors.leftMargin: 10
            anchors.baseline: timeText.baseline
            text: Qt.formatDate(root.today, "dddd, d MMMM")
            color: Theme.grey2
        }
    }

    Grid {
        id: calendarGrid

        readonly property real cellWidth: (width - 26 - 2 * 7) / 7

        width: parent.width
        columns: 8
        columnSpacing: 2
        rowSpacing: 2

        Item { width: 26; height: 22 }

        Repeater {
            model: root.weekdayNames

            delegate: StyledText {
                required property string modelData
                width: calendarGrid.cellWidth
                height: 22
                text: modelData
                color: Theme.grey0
                font.pixelSize: Theme.caption
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Repeater {
            model: root.weekRows * 8

            delegate: Rectangle {
                id: cell

                required property int index
                readonly property int row: Math.floor(index / 8)
                readonly property int column: index % 8
                readonly property bool weekCell: column === 0
                readonly property date day: new Date(root.displayedMonth.getFullYear(), root.displayedMonth.getMonth(), 1 - root.firstDay + row * 7 + Math.max(0, column - 1))
                readonly property bool inMonth: day.getMonth() === root.displayedMonth.getMonth()
                readonly property bool isToday: !weekCell && day.toDateString() === root.today.toDateString()
                readonly property bool currentWeek: weekCell && root.monthOffset === 0 && root.isoWeek(day) === root.isoWeek(root.today)

                width: weekCell ? 26 : calendarGrid.cellWidth
                height: 30
                radius: Theme.radius
                color: isToday ? (pointer.containsMouse ? Theme.activeFillHover : Theme.activeFill)
                    : !weekCell && pointer.containsMouse ? Theme.bg1 : Theme.transparent

                StyledText {
                    anchors.centerIn: parent
                    text: cell.weekCell ? root.isoWeek(cell.day) : cell.day.getDate()
                    color: cell.weekCell ? (cell.currentWeek ? Theme.accent : Theme.grey0)
                        : cell.isToday ? Theme.accent
                        : !cell.inMonth ? Theme.bg4
                        : cell.column >= 6 ? Theme.grey1 : Theme.fg0
                    font.pixelSize: cell.weekCell ? Theme.caption : Theme.body
                    font.weight: cell.isToday ? Font.Bold : Font.Normal
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: !cell.weekCell
                }
            }
        }
    }

    LinkRow {
        icon: NotificationService.doNotDisturb ? "󰂛" : "󰂚"
        label: NotificationService.count > 0 ? NotificationService.count + (NotificationService.count === 1 ? " notification" : " notifications") : "No notifications"
        detail: NotificationService.doNotDisturb ? "Do not disturb" : ""
        onClicked: PopupManager.push("notifications")
    }

    onShownChanged: monthOffset = 0
}
