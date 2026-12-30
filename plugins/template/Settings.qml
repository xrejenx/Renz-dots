import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.modules.nexus.common

// Shown on the plugin's page in the store once it is installed
ColumnLayout {
    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Settings"
    }

    TextFieldRow {
        first: true
        last: true
        label: "Greeting"
        value: MySettings.values.greeting
        onEditingFinished: text => MySettings.values.greeting = text
    }
}
