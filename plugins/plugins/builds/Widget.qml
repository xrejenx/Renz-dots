import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string name: Tr.tr("Website builds")
    readonly property string icon: "rocket_launch"
    readonly property url source: Qt.resolvedUrl("BuildsCard.qml")
    readonly property list<var> types: [
        {
            id: "latest",
            name: Tr.tr("Latest build"),
            height: 4
        },
        {
            id: "history",
            name: Tr.tr("Recent builds"),
            height: 6
        }
    ]
}
