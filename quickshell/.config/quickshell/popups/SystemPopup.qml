pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../components"
import "../config"
import "../services"

// CPU, memory, disk, temperatures and the heaviest processes.
PopupSurface {
    id: root

    popupName: "system"

    function loadColor(percentage: real): color {
        return percentage > 90 ? Theme.critical : percentage > 70 ? Theme.warning : Theme.accent;
    }

    function temperatureColor(celsius: real): color {
        return celsius >= 90 ? Theme.critical : celsius >= 75 ? Theme.warning : Theme.accent;
    }

    PopupHeader {
        title: "System"
        detail: "Linux " + SystemService.kernel + " · " + SystemService.uptime

        IconButton {
            icon: "󰄪"
            onClicked: {
                PopupManager.close();
                Quickshell.execDetached(["kitty", "-e", "btop"]);
            }
        }
    }

    Panel {
        width: parent.width

        PanelHeading {
            label: "CPU · " + SystemService.corePercentages.length + " threads · 60 s"
            value: Math.round(SystemService.cpuPercentage) + "%"
            valueColor: root.loadColor(SystemService.cpuPercentage)
        }

        Sparkline {
            width: parent.width
            height: 56
            values: SystemService.cpuHistory
            autoScale: true
            minimumScale: 44
            samples: SystemService.historyLength
            lineColor: root.loadColor(SystemService.cpuPercentage)
            fillColor: SystemService.cpuPercentage > 90 ? Theme.critFill : SystemService.cpuPercentage > 70 ? Theme.warnFill : Theme.activeFill
        }

        Row {
            id: cores
            width: parent.width
            spacing: 4
            topPadding: 2

            Repeater {
                model: SystemService.corePercentages

                delegate: Column {
                    id: core

                    required property var modelData
                    required property int index

                    width: (cores.width - cores.spacing * Math.max(0, SystemService.corePercentages.length - 1)) / Math.max(1, SystemService.corePercentages.length)
                    spacing: 3

                    Rectangle {
                        width: parent.width
                        height: 26
                        radius: 2
                        color: Theme.bg3
                        clip: true

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: parent.height * core.modelData / 100
                            color: root.loadColor(core.modelData)

                            Behavior on height {
                                NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    StyledText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: core.index
                        color: Theme.grey0
                        font.pixelSize: Theme.caption
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 18

            StyledText {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Load " + SystemService.loadAverage
                color: Theme.grey1
                font.pixelSize: Theme.caption
            }

            StyledText {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: SystemService.cpuFrequencyGHz > 0 ? SystemService.cpuFrequencyGHz.toFixed(1) + " GHz" : ""
                color: Theme.grey1
                font.pixelSize: Theme.caption
            }
        }
    }

    Panel {
        width: parent.width
        spacing: 8

        Repeater {
            model: [
                { label: "Memory", ratio: SystemService.memoryPercentage, text: SystemService.memoryUsedGiB.toFixed(1) + " / " + SystemService.memoryTotalGiB.toFixed(1) + "G" },
                { label: "Swap", ratio: SystemService.swapTotalGiB > 0 ? SystemService.swapUsedGiB / SystemService.swapTotalGiB : 0, text: SystemService.swapUsedGiB.toFixed(1) + " / " + SystemService.swapTotalGiB.toFixed(1) + "G" },
                { label: "Disk /", ratio: SystemService.diskTotalGiB > 0 ? SystemService.diskUsedGiB / SystemService.diskTotalGiB : 0, text: Math.round(SystemService.diskUsedGiB) + " / " + Math.round(SystemService.diskTotalGiB) + "G" }
            ]

            delegate: Item {
                id: usage

                required property var modelData

                width: parent.width
                height: 16

                StyledText {
                    id: usageLabel
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 54
                    text: usage.modelData.label
                    color: Theme.grey1
                    font.pixelSize: Theme.caption
                }

                Meter {
                    anchors.left: usageLabel.right
                    anchors.leftMargin: 10
                    anchors.right: usageText.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    value: usage.modelData.ratio
                }

                StyledText {
                    id: usageText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 92
                    horizontalAlignment: Text.AlignRight
                    text: usage.modelData.text
                    color: Theme.fg0
                    font.pixelSize: Theme.caption
                }
            }
        }
    }

    Row {
        id: temperatures
        width: parent.width
        spacing: Settings.gap

        readonly property real cellWidth: (width - spacing * 3) / 4

        Repeater {
            model: [
                { label: "CPU", value: SystemService.cpuTemperature },
                { label: "NVMe", value: SystemService.nvmeTemperature },
                { label: "Board", value: SystemService.boardTemperature },
                { label: "Wi-Fi", value: SystemService.wifiTemperature }
            ]

            delegate: Kpi {
                required property var modelData
                width: temperatures.cellWidth
                label: modelData.label
                value: modelData.value > 0 ? Math.round(modelData.value) + "°" : "—"
                valueColor: modelData.value > 0 ? root.temperatureColor(modelData.value) : Theme.grey1
            }
        }
    }

    SectionHeader {
        text: "Processes"

        Segmented {
            anchors.verticalCenter: parent.verticalCenter
            width: 150
            small: true
            options: [{ value: "cpu", label: "CPU" }, { value: "memory", label: "Memory" }]
            current: SystemService.processSort
            onSelected: value => SystemService.processSort = value
        }
    }

    ProcessTable {
        width: parent.width
        count: 7
        bottomPadding: 2
    }

    onShownChanged: {
        if (!shown)
            SystemService.processSort = "cpu";
    }
}
