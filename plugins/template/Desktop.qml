import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components

// Drawn over the desktop's icons and widgets, on every screen
Item {
    id: root

    required property QtObject host

    StyledText {
        anchors.centerIn: parent
        text: MySettings.values.greeting
        color: Colours.palette.primary
        font: Tokens.font.headline.small
    }
}
