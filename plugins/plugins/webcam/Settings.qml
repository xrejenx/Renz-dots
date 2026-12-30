import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.modules.nexus.common

ColumnLayout {
    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: Tr.tr("Picture")
    }

    ToggleRow {
        first: true
        last: true
        text: Tr.tr("Mirror the picture")
        subtext: Tr.tr("Flip it sideways, the way a mirror shows you")
        checked: WebcamSettings.values.mirror
        onToggled: WebcamSettings.values.mirror = checked
    }
}
