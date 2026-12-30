pragma Singleton

import Quickshell.Io
import qs.components.plugins

PluginSettings {
    property alias values: values

    plugin: "screentime"

    JsonAdapter {
        id: values

        // Whether websites are recorded as well, by domain, in browsers built on Firefox
        property bool websites: true
    }
}
