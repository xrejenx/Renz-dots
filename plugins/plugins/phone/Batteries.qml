import QtQuick
import Caelestia.I18n
// Own singletons last: the implicit import of this directory loses to a shell module exporting the
// same name, and an older file of that name left in an installed shell would be the one this gets
import "."

// The phones' charge, for the desktop's batteries widget. KDE Connect reports -1 until a phone has
// sent a reading
QtObject {
    readonly property var devices: KdeConnect.devices.filter(d => (d.batteryCharge ?? -1) >= 0).map(phone => ({
                name: phone.name,
                detail: phone.batteryCharging ? Tr.tr("Charging") : Tr.tr("Phone"),
                icon: "smartphone",
                value: phone.batteryCharge / 100,
                charging: phone.batteryCharging
            }))
}
