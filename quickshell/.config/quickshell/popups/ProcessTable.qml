pragma ComponentBehavior: Bound

import QtQuick
import "../components"
import "../config"
import "../services"

// Compact process table: program, pid, cpu, memory. Sorted by SystemService.processSort unless
// `sort` is given.
Column {
    id: root

    property int count: 4
    property string sort: ""
    readonly property var rows: {
        const key = sort.length > 0 ? sort : SystemService.processSort;
        return SystemService.processes.slice().sort((a, b) => key === "memory" ? b.memoryKiB - a.memoryKiB : b.cpu - a.cpu).slice(0, count);
    }

    width: parent ? parent.width : 300
    spacing: 0

    component Cell: StyledText {
        font.pixelSize: Theme.caption
        color: Theme.grey2
        elide: Text.ElideRight
    }

    Item {
        width: parent.width
        height: 18

        Cell { x: 0; width: parent.width - 170; text: "Program"; color: Theme.grey0 }
        Cell { x: parent.width - 170; width: 60; horizontalAlignment: Text.AlignRight; text: "Pid"; color: Theme.grey0 }
        Cell { x: parent.width - 110; width: 50; horizontalAlignment: Text.AlignRight; text: "Cpu"; color: Theme.grey0 }
        Cell { x: parent.width - 60; width: 60; horizontalAlignment: Text.AlignRight; text: "Mem"; color: Theme.grey0 }
    }

    Repeater {
        model: root.rows

        delegate: Item {
            id: processRow

            required property var modelData

            width: root.width
            height: 21

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.bg2
            }

            Cell { x: 0; width: parent.width - 176; anchors.verticalCenter: parent.verticalCenter; text: processRow.modelData.name; color: Theme.fg0 }
            Cell { x: parent.width - 170; width: 60; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: processRow.modelData.pid }
            Cell { x: parent.width - 110; width: 50; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: processRow.modelData.cpu.toFixed(1) + "%" }
            Cell { x: parent.width - 60; width: 60; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: SystemService.formatKiB(processRow.modelData.memoryKiB) }
        }
    }

    StyledText {
        visible: root.rows.length === 0
        height: 24
        text: "Reading processes…"
        color: Theme.grey0
        font.pixelSize: Theme.caption
    }
}
