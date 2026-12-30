import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string name: Tr.tr("Phone")
    readonly property string icon: "smartphone"
    readonly property url source: Qt.resolvedUrl("PhoneCard.qml")
    readonly property list<var> types: [
        {
            id: "card",
            name: Tr.tr("Card"),
            height: 4
        },
        {
            id: "compact",
            name: Tr.tr("Compact"),
            height: 2,
            width: 6
        }
    ]
}
