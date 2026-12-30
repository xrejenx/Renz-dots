pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.services

// The whole snowfall, when it is set to fall in front of windows
Item {
    id: root

    required property QtObject host
    readonly property bool shown: SnowSettings.values.inFront

    Loader {
        anchors.fill: parent
        asynchronous: true
        active: root.shown

        sourceComponent: Snow {
            screen: root.host.screen
            capLayer: caps
            windowCapLayer: null
            ledgeSource: root.host.desk?.widgetEdges ?? null
            ledgesHidden: root.host.desk?.widgetsHidden ?? true
            ledgeOpacity: root.host.desk?.widgetsOpacity ?? 0
            ledgeRadius: Tokens.rounding.extraLarge
            floorInset: root.host.desk?.floorInset ?? 0
            running: PowerSaving.animations
        }
    }

    Item {
        id: caps

        anchors.fill: parent
    }
}
