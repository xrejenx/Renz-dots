import QtQuick
import Caelestia.I18n
// Own singletons last: the implicit import of this directory loses to a shell module exporting the
// same name, and an older file of that name left in an installed shell would be the one this gets
import "."

// The card in the utilities panel
QtObject {
    readonly property string name: Tr.tr("Phone share")
    readonly property string icon: "smartphone"
    readonly property string description: Tr.tr("Send files to your phone")
    // A phone waiting to be paired still counts, since pairing happens on the card, and so does a daemon
    // that is not running, since the card is where that is explained
    readonly property bool shown: !PhoneSettings.values.autoHide || !KdeConnect.available || KdeConnect.devices.length > 0 || KdeConnect.unpairedDevices.length > 0
    readonly property bool takesFiles: true
    readonly property url source: Qt.resolvedUrl("PhoneShare.qml")
}
