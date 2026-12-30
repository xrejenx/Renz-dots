import QtQuick

// Builds are followed from the start, so one is caught whether or not its card is on the desktop,
// and only for as long as the plugin is installed
QtObject {
    Component.onCompleted: Builds.enabled = true
    Component.onDestruction: Builds.enabled = false
}
