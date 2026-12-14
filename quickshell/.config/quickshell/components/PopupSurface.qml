import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../config"
import "../services"

PopupWindow {
    id: root

    default property alias contentData: body.data
    required property Item anchorItem
    // Where the popup sits when it was pushed from another menu (the control-center chip), so drilling
    // in keeps it in place instead of jumping across the bar.
    property Item drillAnchor: null
    property string popupName: ""
    property string screenName: ""
    property bool shown: PopupManager.isOpen(popupName, screenName)
    property int surfaceWidth: Settings.popupWidth
    property int contentPadding: Settings.popupPadding
    property bool needsKeyboardFocus: false
    property bool pointerEntered: false
    // While set, Escape emits cancelRequested() instead of going back (e.g. a pending confirmation).
    property bool hasPendingAction: false
    property real progress: shown ? 1 : 0
    readonly property alias hovered: popupHover.hovered

    signal cancelRequested()
    // Latched when the popup opens so it does not jump to its own chip while fading out after Back.
    property bool drilled: false
    readonly property Item effectiveAnchor: drilled && drillAnchor ? drillAnchor : anchorItem

    // Stay mapped until the fade-out finishes.
    visible: progress > 0
    implicitWidth: surfaceWidth
    // The header sits flush with the top edge, so only the sides and bottom get padding.
    implicitHeight: body.implicitHeight + contentPadding
    color: Theme.transparent

    anchor.item: effectiveAnchor
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: Settings.popupMargin
    anchor.adjustment: PopupAdjustment.All

    Behavior on progress {
        NumberAnimation { duration: Settings.animationFast; easing.type: Easing.OutCubic }
    }

    onShownChanged: {
        pointerEntered = false;
        if (shown) {
            drilled = PopupManager.canGoBack && drillAnchor !== null;
            anchor.updateAnchor();
        }
    }
    onEffectiveAnchorChanged: {
        if (shown)
            anchor.updateAnchor();
    }
    onClosed: {
        if (popupName.length > 0 && PopupManager.isOpen(popupName, screenName))
            PopupManager.close();
    }

    Rectangle {
        id: frame
        width: parent.width
        height: parent.height
        y: (1 - root.progress) * -6
        opacity: root.progress
        radius: Theme.radius
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        HoverHandler {
            id: popupHover
            onHoveredChanged: {
                if (hovered)
                    root.pointerEntered = true;
            }
        }

        Column {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: root.contentPadding
            anchors.rightMargin: root.contentPadding
            spacing: 8
        }
    }

    // Hyprland's focus grab gives the popup keyboard input even when it was opened from a shortcut,
    // where Qt's xdg_popup grab fails because the bar never received input. Clicking outside clears it.
    HyprlandFocusGrab {
        active: root.needsKeyboardFocus && root.shown
        windows: [root]
        onCleared: {
            if (root.popupName.length > 0 && PopupManager.isOpen(root.popupName, root.screenName))
                PopupManager.close();
        }
    }

    // Dismiss after deliberate pointer use without grabbing the keyboard.
    Timer {
        interval: 700
        running: root.shown
            && root.popupName.length > 0
            && root.pointerEntered
            && !popupHover.hovered
            && !(root.effectiveAnchor && root.effectiveAnchor.hovered)
        onTriggered: {
            if (PopupManager.isOpen(root.popupName, root.screenName))
                PopupManager.close();
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: {
            if (root.hasPendingAction)
                root.cancelRequested();
            else if (PopupManager.canGoBack)
                PopupManager.back();
            else
                PopupManager.close();
        }
    }
}
