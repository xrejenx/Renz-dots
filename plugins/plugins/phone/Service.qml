import QtQuick
import Quickshell
// Own singletons last: the implicit import of this directory loses to a shell module exporting the
// same name, and an older file of that name left in an installed shell would be the one this gets
import "."

// Runs the KDE Connect daemon while the plugin is installed, and has the strip that sits over a
// mirrored phone's window
Scope {
    function stop(): void {
        KdeConnect.runDaemon = false;
    }

    Component.onCompleted: KdeConnect.runDaemon = true

    MirrorBar {}
}
