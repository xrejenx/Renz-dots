import QtQuick
import Quickshell
import qs.services

// One mirror window per screen, so it can open on the screen the menu was used on; only the one it
// was opened on is drawn. The camera is only on while that window is shown, so its light goes out
// when it closes
Scope {
    Component.onDestruction: Webcam.close()

    Variants {
        model: Screens.screens

        WebcamWindow {}
    }
}
