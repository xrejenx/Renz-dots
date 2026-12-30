pragma ComponentBehavior: Bound

import QtQuick
import qs.services

// A string along the top of the screen, its ends hidden by the frame
Item {
    id: root

    required property QtObject host

    Loader {
        width: root.width
        active: LightsSettings.values.screen && !root.host.fullscreen

        sourceComponent: LightString {
            sag: 12
            animate: PowerSaving.animations
        }
    }
}
