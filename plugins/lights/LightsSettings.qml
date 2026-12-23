pragma Singleton

import Quickshell.Io
import qs.components.plugins

PluginSettings {
    property alias values: values

    plugin: "lights"

    JsonAdapter {
        id: values

        // Hang a string along the top edge of every screen
        property bool screen: true
        // Wrap a string around the settings window
        property bool settings: true
        // "twinkle" (each bulb at its own pace), "chase" (a wave running along) or "steady"
        property string pattern: "twinkle"
        // "classic" (red, green, gold, blue), "warm" (warm white), "candy" (red and white), "theme"
        // or "custom" (customColours, in order along the string)
        property string colours: "classic"
        property list<string> customColours: ["#ff3b30", "#ffcc00", "#2f8cff"]
        // Space between bulbs, in pixels
        property int spacing: 34
    }
}
