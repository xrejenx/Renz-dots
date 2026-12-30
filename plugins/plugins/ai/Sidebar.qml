import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string name: Tr.tr("AI chat")
    readonly property string icon: "forum"
    readonly property bool enabled: AiSettings.values.chat
    readonly property url source: Qt.resolvedUrl("Chat.qml")
}
