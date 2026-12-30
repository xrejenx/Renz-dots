pragma ComponentBehavior: Bound

import QtQuick
import qs.services

// A set of lights round the settings window's edges, hanging inwards
Loader {
    id: root

    property QtObject host

    active: LightsSettings.values.settings

    sourceComponent: Item {
        id: frame

        readonly property real inset: 4

        component Side: LightString {
            transformOrigin: Item.TopLeft
            sag: 7
            bulbSize: 6
            animate: PowerSaving.animations
        }

        // Top
        Side {
            x: frame.inset
            width: frame.width - frame.inset * 2
        }

        // Bottom, hanging upwards
        Side {
            x: frame.width - frame.inset
            y: frame.height
            width: frame.width - frame.inset * 2
            rotation: 180
        }

        // Left, hanging to the right
        Side {
            y: frame.height - frame.inset
            width: frame.height - frame.inset * 2
            rotation: -90
        }

        // Right, hanging to the left
        Side {
            x: frame.width
            y: frame.inset
            width: frame.height - frame.inset * 2
            rotation: 90
        }
    }
}
