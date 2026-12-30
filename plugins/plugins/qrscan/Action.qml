import QtQuick
import Caelestia.I18n
import qs.services

// Picks a part of the screen with the shell's own region picker, which hands qrscan.sh a picture of it
QtObject {
    readonly property string name: Tr.tr("QR & barcode scanner")
    readonly property string icon: "qr_code_scanner"
    readonly property string description: Tr.tr("Capture a region and copy the QR code or barcode in it")
    readonly property string command: "qrscan"
    readonly property list<string> places: ["launcher", "menu"]
    readonly property string keybind: "SUPER + SHIFT + Q"
    readonly property bool capturesScreen: true

    function run(screen: string): void {
        const script = decodeURIComponent(Qt.resolvedUrl("qrscan.sh").toString().slice(7));
        ShellState.runRegionTool(script, QrSettings.values.action === "open" ? ["open"] : []);
    }
}
