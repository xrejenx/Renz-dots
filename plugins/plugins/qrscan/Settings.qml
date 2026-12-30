import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components.controls
import qs.modules.nexus.common

ColumnLayout {
    id: root

    readonly property list<MenuItem> actionItems: [
        MenuItem {
            value: "copy"
            text: Tr.tr("Copy to clipboard")
            icon: "content_copy"
        },
        MenuItem {
            value: "open"
            text: Tr.tr("Open it")
            icon: "open_in_new"
        }
    ]

    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: Tr.tr("After scanning")
    }

    SelectRow {
        first: true
        last: true
        label: Tr.tr("What to do with the code")
        subtext: Tr.tr("Copy it, or open it straight away: a link in your browser, a file in its own app")
        menuItems: root.actionItems
        active: root.actionItems.find(i => i.value === QrSettings.values.action) ?? root.actionItems[0]
        onSelected: item => QrSettings.values.action = item.value
    }
}
