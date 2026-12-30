pragma Singleton

import Quickshell.Io
import qs.components.plugins

// Saved in ~/.config/caelestia/plugins/my-plugin.json
PluginSettings {
    property alias values: values

    plugin: "my-plugin"

    JsonAdapter {
        id: values

        property string greeting: "Hello from my plugin"
    }
}
