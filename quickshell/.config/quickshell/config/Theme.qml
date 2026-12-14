pragma Singleton

import QtQuick
import Quickshell

// Gruvbox Material Dark Hard, "Tint" system. Green is the only accent; yellow and red mean warning and
// critical. State is shown as a tinted fill with coloured text, never as a border or underline.
Singleton {
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property string iconFontFamily: "Symbols Nerd Font"

    // Surfaces, darkest to lightest.
    readonly property color bgDim: "#141617"
    readonly property color bg0: "#1d2021"
    readonly property color bg1: "#282828"
    readonly property color bg2: "#32302f"
    readonly property color bg3: "#3c3836"
    readonly property color bg4: "#504945"

    // Text, strongest to weakest.
    readonly property color fg1: "#ddc7a1"
    readonly property color fg0: "#d4be98"
    readonly property color grey2: "#a89984"
    readonly property color grey1: "#928374"
    readonly property color grey0: "#7c6f64"

    readonly property color accent: "#a9b665"
    readonly property color warning: "#d8a657"
    readonly property color critical: "#ea6962"
    readonly property color aqua: "#89b482"
    readonly property color blue: "#7daea3"

    // Tints: the accent colours mixed into bg0. Selected and active things sit on these.
    readonly property color activeFill: "#333e34"
    readonly property color activeFillHover: "#3c493d"
    readonly property color warnFill: "#473c29"
    readonly property color critFill: "#442e2d"
    readonly property color netFill: "#2e3b3b"

    readonly property color transparent: "transparent"
    readonly property color barBackground: bg0
    readonly property color surface: bg0
    readonly property color raised: bg1
    readonly property color hover: bg2
    readonly property color pressed: bg3
    readonly property color border: bg3

    readonly property int radius: 3

    // Type scale in logical pixels.
    readonly property int note: 11
    readonly property int caption: 11
    readonly property int label: 13
    readonly property int body: 14
    readonly property int title: 15
    readonly property int display: 28
    readonly property int icon: 16
    readonly property int barText: 14
    readonly property int barIcon: 15
    readonly property int iconLarge: 19
}
