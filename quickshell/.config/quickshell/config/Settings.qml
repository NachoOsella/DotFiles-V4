pragma Singleton

import Quickshell

Singleton {
    readonly property int barHeight: 30
    // Bar modules are 22px chips inside the 30px bar.
    readonly property int chipHeight: 22
    readonly property int barPadding: 4
    readonly property int mediaMaxWidth: 460
    readonly property int popupWidth: 420
    readonly property int popupMargin: 4
    readonly property int popupPadding: 10
    readonly property int headerHeight: 40
    readonly property int rowHeight: 38
    readonly property int sliderHeight: 30
    readonly property int tileHeight: 50
    readonly property int gap: 6
    readonly property int animationFast: 120
    readonly property int animationNormal: 200
    // Toast lifetime. Apps can ask for their own timeout, but it is kept inside these bounds.
    readonly property int notificationTimeout: 4000
    readonly property int notificationMinTimeout: 2000
    readonly property int notificationMaxTimeout: 8000
    // SUPER+1..0 map to workspaces 1..10. The first ones stay visible even when empty; with two monitors
    // workspace 6 is the laptop's default (hypr/monitors.lua), so it joins them.
    readonly property int workspaceCount: 10
    readonly property int persistentWorkspaces: 5
    readonly property int persistentWorkspacesDual: 6
    readonly property int volumeStep: 5
    readonly property real memoryWarningRatio: 0.8
}
