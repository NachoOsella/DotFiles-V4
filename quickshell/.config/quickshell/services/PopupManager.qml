pragma Singleton

import QtQuick
import Quickshell

// One popup at a time per shell. Menus opened from another menu (control center → network) are
// pushed onto `stack`, so Back and Escape return to where you came from.
Singleton {
    id: root

    property string activePopup: ""
    property string activeScreen: ""
    property string pendingPopup: ""
    property string pendingScreen: ""
    property var stack: []
    readonly property bool canGoBack: stack.length > 0
    // The menu the user opened from the bar; its chip stays highlighted while drilled in.
    readonly property string rootPopup: stack.length > 0 ? stack[0] : activePopup.length > 0 ? activePopup : pendingPopup

    function toggle(name: string, screenName: string): void {
        const screen = activeScreen.length > 0 ? activeScreen : pendingScreen;
        if (rootPopup === name && screen === screenName) {
            close();
            return;
        }
        open(name, screenName);
    }

    function open(name: string, screenName: string): void {
        stack = [];
        if (activePopup.length > 0) {
            pendingPopup = name;
            pendingScreen = screenName;
            activePopup = "";
            activeScreen = "";
            switchTimer.restart();
            return;
        }
        activePopup = name;
        activeScreen = screenName;
    }

    // Open `name` in place of the current popup, remembering the current one.
    function push(name: string): void {
        if (activePopup.length === 0)
            return;
        stack = stack.concat([activePopup]);
        activePopup = name;
    }

    function back(): void {
        if (stack.length === 0) {
            close();
            return;
        }
        const previous = stack[stack.length - 1];
        stack = stack.slice(0, -1);
        activePopup = previous;
    }

    function close(): void {
        switchTimer.stop();
        stack = [];
        pendingPopup = "";
        pendingScreen = "";
        activePopup = "";
        activeScreen = "";
    }

    function isOpen(name: string, screenName: string): bool {
        return activePopup === name && activeScreen === screenName;
    }

    // True for the chip that owns the open popup, including while a sub-menu is pushed.
    function isRoot(name: string, screenName: string): bool {
        return rootPopup === name && (activeScreen === screenName || pendingScreen === screenName);
    }

    Timer {
        id: switchTimer
        interval: 60
        onTriggered: {
            root.activePopup = root.pendingPopup;
            root.activeScreen = root.pendingScreen;
            root.pendingPopup = "";
            root.pendingScreen = "";
        }
    }
}
