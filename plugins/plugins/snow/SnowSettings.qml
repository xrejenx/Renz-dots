pragma Singleton

import Quickshell.Io
import qs.components.plugins

PluginSettings {
    property alias values: values

    plugin: "snow"

    JsonAdapter {
        id: values

        // How many flakes are in the air at once, per screen
        property int amount: 150
        // How fast they fall, as a multiple of the usual
        property real speed: 1
        // A steady push sideways: negative blows to the left, positive to the right (-1 - 1)
        property real wind: 0
        // Whether flakes land and build up on top of the desktop widgets
        property bool settle: true
        // Whether flakes pile up along the bottom edge of the screen
        property bool ground: true
        // Whether snow builds up on the top edges of windows, and falls off them when they move
        property bool windows: true
        // Whether the flakes fall in front of windows rather than behind them
        property bool inFront: false
        // Step the fall every frame, at the screen's full refresh rate, rather than 60 times a
        // second (30 on battery). Smoother, for recording, but costs a good deal more CPU
        property bool smooth: false
    }
}
