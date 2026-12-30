pragma Singleton

import Quickshell.Io
import qs.components.plugins

PluginSettings {
    property alias values: values

    plugin: "equalizer"

    JsonAdapter {
        id: values

        // Whether it drives the equalizer in EasyEffects rather than the PipeWire one
        property bool easyEffects: false
    }
}
