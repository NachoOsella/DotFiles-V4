pragma ComponentBehavior: Bound

import QtQuick
import "../components"
import "../config"
import "../services"

PopupSurface {
    id: root

    popupName: "network"
    needsKeyboardFocus: true
    property var pendingNetwork: null
    property string connectionError: ""
    readonly property var connectedNetwork: NetworkService.networks.find(network => network.connected) ?? null
    readonly property var otherNetworks: NetworkService.networks
        .filter(network => !network.connected)
        .sort((a, b) => b.signalStrength - a.signalStrength)
        .slice(0, 8)

    function securityLabel(network: var): string {
        return network.type === "open" ? "open" : network.type === "8021x" ? "Enterprise" : "WPA2";
    }

    function activateNetwork(network: var): void {
        if (!network)
            return;
        connectionError = "";
        if (network.connected || network.known || network.type === "open") {
            pendingNetwork = null;
            NetworkService.connectNetwork(network, "");
        } else if (pendingNetwork === network) {
            pendingNetwork = null;
        } else {
            pendingNetwork = network;
        }
    }

    PopupHeader {
        title: "Network"
        detail: "iwd" + (NetworkService.interfaceName.length > 0 ? " · " + NetworkService.interfaceName : "")

        IconButton {
            visible: NetworkService.wifiEnabled
            anchors.verticalCenter: parent.verticalCenter
            icon: "󰑓"
            onClicked: NetworkService.refreshScan()
        }

        Item {
            width: 42
            height: 28

            Switch {
                anchors.centerIn: parent
                checked: NetworkService.wifiEnabled
                enabled: NetworkService.wifiAvailable
                onToggled: NetworkService.toggleWifi()
            }
        }
    }

    EmptyState {
        visible: !NetworkService.wifiEnabled && !NetworkService.wiredConnected
        icon: "󰖪"
        title: NetworkService.wifiAvailable ? "Wi-Fi is off" : "Wi-Fi unavailable"
        detail: NetworkService.wifiAvailable ? "Turn it on to scan for networks." : "No wireless device found."
    }

    // Active connection.
    Rectangle {
        visible: NetworkService.wifiEnabled || NetworkService.wiredConnected
        width: parent.width
        height: heroColumn.implicitHeight + 20
        radius: Theme.radius
        color: NetworkService.connected ? Theme.activeFill : Theme.bg1

        Column {
            id: heroColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 10

            Item {
                width: parent.width
                height: 34

                Icon {
                    id: heroIcon
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    text: NetworkService.wiredConnected ? "󰈀" : NetworkService.wifiIcon(NetworkService.signalStrength)
                    color: NetworkService.connected ? Theme.accent : Theme.grey0
                    font.pixelSize: 22
                }

                Column {
                    anchors.left: heroIcon.right
                    anchors.leftMargin: 10
                    anchors.right: disconnectButton.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter

                    StyledText {
                        width: parent.width
                        text: NetworkService.connected ? NetworkService.connectionLabel : "Not connected"
                        color: Theme.fg1
                        font.weight: Font.DemiBold
                    }

                    StyledText {
                        width: parent.width
                        text: !NetworkService.connected ? "Pick a network below"
                            : NetworkService.wiredConnected ? "Connected · wired"
                            : "Connected" + (root.connectedNetwork ? " · " + root.securityLabel(root.connectedNetwork) : "")
                        color: Theme.grey2
                        font.pixelSize: Theme.caption
                    }
                }

                TextButton {
                    id: disconnectButton
                    visible: root.connectedNetwork !== null
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "Disconnect"
                    baseColor: Theme.bg0
                    onClicked: NetworkService.connectNetwork(root.connectedNetwork, "")
                }
            }

            Row {
                id: facts
                visible: NetworkService.connected
                width: parent.width
                spacing: 6

                Repeater {
                    model: [
                        { label: "Signal", value: NetworkService.wiredConnected ? "wired" : Math.round(NetworkService.signalStrength * 100) + "%" },
                        { label: "Address", value: NetworkService.address || "—" },
                        { label: "Gateway", value: NetworkService.gateway || "—" }
                    ]

                    delegate: Column {
                        required property var modelData
                        width: (facts.width - facts.spacing * 2) / 3

                        StyledText {
                            width: parent.width
                            text: parent.modelData.label
                            color: Theme.grey2
                            font.pixelSize: Theme.caption
                        }

                        StyledText {
                            width: parent.width
                            text: parent.modelData.value
                            color: Theme.fg1
                            font.pixelSize: Theme.label
                        }
                    }
                }
            }
        }
    }

    Panel {
        visible: NetworkService.connected
        width: parent.width

        Item {
            width: parent.width
            height: 18

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12

                StyledText {
                    text: "↓ " + NetworkService.formatRate(NetworkService.downloadBitsPerSecond)
                    color: Theme.aqua
                    font.pixelSize: Theme.label
                    font.weight: Font.DemiBold
                }

                StyledText {
                    text: "↑ " + NetworkService.formatRate(NetworkService.uploadBitsPerSecond)
                    color: Theme.grey2
                    font.pixelSize: Theme.label
                    font.weight: Font.DemiBold
                }
            }

            StyledText {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "60 s"
                color: Theme.grey1
                font.pixelSize: Theme.caption
            }
        }

        Sparkline {
            width: parent.width
            height: 34
            values: NetworkService.downloadHistory
            secondary: NetworkService.uploadHistory
            samples: NetworkService.historyLength
            autoScale: true
            minimumScale: 100000
            lineColor: Theme.aqua
            fillColor: Theme.netFill
            secondaryColor: Theme.grey2
        }
    }

    StyledText {
        visible: root.connectionError.length > 0
        width: parent.width
        text: root.connectionError
        color: Theme.warning
        font.pixelSize: Theme.caption
        wrapMode: Text.Wrap
    }

    SectionHeader {
        visible: NetworkService.wifiEnabled
        text: "Networks"
        note: root.otherNetworks.length + " found"
    }

    Column {
        visible: NetworkService.wifiEnabled
        width: parent.width
        spacing: 2

        Repeater {
            model: NetworkService.wifiEnabled ? root.otherNetworks : []

            delegate: Column {
                id: networkEntry

                required property var modelData
                readonly property bool expanded: root.pendingNetwork !== null && root.pendingNetwork.path === modelData.path

                width: parent.width

                PopupRow {
                    width: parent.width
                    icon: NetworkService.wifiIcon(networkEntry.modelData.signalStrength)
                    label: networkEntry.modelData.name
                    sublabel: networkEntry.modelData.stateChanging ? "Connecting…"
                        : root.securityLabel(networkEntry.modelData) + (networkEntry.modelData.known ? " · saved" : "")
                    detail: (networkEntry.modelData.type === "open" ? "" : "󰌾 ") + Math.round(networkEntry.modelData.signalStrength * 100) + "%"
                    hoverDetail: networkEntry.modelData.known || networkEntry.modelData.type === "open" ? "Connect" : "Join"
                    interactive: !networkEntry.modelData.stateChanging
                    expanded: networkEntry.expanded
                    onClicked: root.activateNetwork(networkEntry.modelData)
                }

                Rectangle {
                    visible: networkEntry.expanded
                    width: parent.width
                    height: 40
                    radius: Theme.radius
                    color: Theme.bg1

                    Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: 38
                        anchors.right: joinButton.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        height: 28
                        radius: Theme.radius
                        color: Theme.bg0
                        border.width: 1
                        border.color: passwordInput.activeFocus ? Theme.accent : Theme.border

                        TextInput {
                            id: passwordInput
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            color: Theme.fg1
                            selectionColor: Theme.bg4
                            selectedTextColor: Theme.fg1
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.label
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            clip: true
                            onAccepted: joinButton.clicked()

                            StyledText {
                                visible: passwordInput.text.length === 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Password"
                                color: Theme.grey0
                                font.pixelSize: Theme.label
                            }
                        }
                    }

                    TextButton {
                        id: joinButton
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        label: "Connect"
                        tone: "primary"
                        enabled: passwordInput.text.length > 0
                        onClicked: {
                            NetworkService.connectNetwork(root.pendingNetwork, passwordInput.text);
                            passwordInput.text = "";
                            root.pendingNetwork = null;
                        }
                    }

                    onVisibleChanged: {
                        passwordInput.text = "";
                        if (visible)
                            passwordInput.forceActiveFocus();
                    }
                }
            }
        }
    }

    Connections {
        target: NetworkService
        function onConnectionError(message: string): void {
            root.connectionError = message;
        }
    }

    onShownChanged: {
        if (shown) {
            NetworkService.refreshScan();
        } else {
            pendingNetwork = null;
            connectionError = "";
        }
    }
}
