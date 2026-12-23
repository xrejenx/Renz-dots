import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.modules.nexus.common

ColumnLayout {
    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: Tr.tr("Phone share")
    }

    ToggleRow {
        first: true
        last: true
        text: Tr.tr("Hide when no phone is connected")
        subtext: Tr.tr("Only show the phone card while a phone is in reach, including one waiting to be paired")
        checked: PhoneSettings.values.autoHide
        onToggled: PhoneSettings.values.autoHide = checked
    }
}
