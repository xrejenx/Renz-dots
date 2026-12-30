pragma Singleton

import Quickshell.Io
import qs.components.plugins

PluginSettings {
    property alias values: values

    plugin: "ai"

    JsonAdapter {
        id: values

        // Where it shows
        property bool search: true
        property bool chat: true

        // The service to ask: one of the ids in Ai.qml. The key is for that service, and an empty
        // address or model leaves it to the service's own
        property string provider: "gemini"
        property string apiKey: ""
        property string baseUrl: ""
        property string model: ""
    }
}
