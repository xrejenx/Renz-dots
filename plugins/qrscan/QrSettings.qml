pragma Singleton

import Quickshell.Io
import qs.components.plugins

PluginSettings {
    property alias values: values

    plugin: "qrscan"

    JsonAdapter {
        id: values

        // What a code it reads is for: "copy" puts it on the clipboard, "open" opens it with whatever
        // the desktop has for it
        property string action: "copy"
    }
}
