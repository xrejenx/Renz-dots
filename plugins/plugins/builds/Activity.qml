import QtQuick
import Caelestia.I18n

// A build beside the notch while it runs, or in the taskbar when the notch cannot show it. One that has
// just finished brings the notch down with the result
QtObject {
    readonly property string name: Tr.tr("Builds")
    readonly property bool shown: Builds.enabled && Builds.notchWanted
    readonly property bool urgent: Builds.flashing
    readonly property url bubble: Qt.resolvedUrl("Bubble.qml")
    readonly property url bar: Qt.resolvedUrl("BuildRing.qml")
    readonly property url details: Qt.resolvedUrl("BuildDetails.qml")
}
