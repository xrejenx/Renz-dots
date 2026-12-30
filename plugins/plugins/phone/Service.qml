import QtQuick
import Quickshell

// Runs the KDE Connect daemon while the plugin is installed, and has the strip that sits over a
// mirrored phone's window
Scope {
    function stop(): void {
        KdeConnect.runDaemon = false;
    }

    Component.onCompleted: KdeConnect.runDaemon = true

    MirrorBar {}
}
