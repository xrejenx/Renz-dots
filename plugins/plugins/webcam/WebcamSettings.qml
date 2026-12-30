pragma Singleton

import Quickshell.Io
import qs.components.plugins

PluginSettings {
    property alias values: values

    plugin: "webcam"

    JsonAdapter {
        id: values

        // Whether the picture is flipped sideways, the way a mirror shows it
        property bool mirror: true
    }
}
