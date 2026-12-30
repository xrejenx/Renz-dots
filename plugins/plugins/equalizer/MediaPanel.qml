import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string name: Tr.tr("Equalizer")
    readonly property string icon: "equalizer"
    readonly property url source: Qt.resolvedUrl("EqualizerTab.qml")
}
