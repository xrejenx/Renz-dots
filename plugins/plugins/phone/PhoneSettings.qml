pragma Singleton

import Quickshell.Io
import qs.components.plugins

PluginSettings {
    property alias values: values

    plugin: "phone"

    JsonAdapter {
        id: values

        // Whether the card in the utilities panel hides while no phone is in reach
        property bool autoHide: false
    }
}
