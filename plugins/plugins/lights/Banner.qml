import QtQuick
import Caelestia.Config
import qs.services

// The string along the festive banner in the plugin store
Item {
    property QtObject host

    LightString {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.large
        sag: 8
        bulbSize: 7
        colours: "classic"
        pattern: "twinkle"
        animate: PowerSaving.animations
    }
}
