pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.services

// The snowfall on the wallpaper, under the clock, the cards and every window. What settles on the
// cards is drawn above them
Loader {
    id: root

    required property QtObject host

    asynchronous: true
    active: !SnowSettings.values.inFront

    sourceComponent: Snow {
        screen: root.host.screen
        capLayer: root.host.aboveWidgets
        // Snow on windows is switched off for now: it wasn't good enough yet. An item above the
        // windows here (and in Overlay.qml) brings it back
        windowCapLayer: null
        ledgeSource: root.host.widgetEdges
        ledgesHidden: root.host.widgetsHidden
        ledgeOpacity: root.host.widgetsOpacity
        ledgeRadius: Tokens.rounding.extraLarge
        floorInset: root.host.floorInset
        pointerActive: root.host.pointerActive
        pointer: root.host.pointer
        running: !root.host.covered && PowerSaving.animations
    }
}
