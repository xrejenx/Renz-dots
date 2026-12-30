import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string name: Tr.tr("Music")
    readonly property string icon: "library_music"
    readonly property bool leading: true
    readonly property url source: Qt.resolvedUrl("LibraryTab.qml")
    readonly property url footer: Qt.resolvedUrl("LocalControls.qml")
}
