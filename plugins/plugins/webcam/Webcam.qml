pragma Singleton

import Quickshell
import qs.services

// Whether the mirror is up, and on which screen. The window is WebcamWindow.qml
Singleton {
    id: root

    // Whether the mirror is on screen
    property bool open: false
    // The screen it is on, empty while it is closed
    property string screenName: ""

    // Opens it on the focused screen, or closes it when it is already up
    function toggle(): void {
        if (root.open) {
            root.close();
            return;
        }

        root.openOn(Hypr.focusedMonitor?.name ?? "");
    }

    function openOn(name: string): void {
        root.screenName = name || (Quickshell.screens[0]?.name ?? "");
        root.open = true;
    }

    function close(): void {
        root.open = false;
        root.screenName = "";
    }
}
