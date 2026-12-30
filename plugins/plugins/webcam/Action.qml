import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string name: Tr.tr("Webcam mirror")
    readonly property string icon: "videocam"
    readonly property string description: Tr.tr("Show a live picture from the webcam")
    readonly property string command: "webcam"
    readonly property bool active: Webcam.open

    // The right-click menu says which screen it was opened on, and opens it there. Anywhere else has
    // it on the focused one, and closes it when it is already up
    function run(screen: string): void {
        if (screen)
            Webcam.openOn(screen);
        else
            Webcam.toggle();
    }
}
