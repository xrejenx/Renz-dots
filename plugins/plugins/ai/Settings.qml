pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components.controls
import qs.modules.nexus.common

// It can show in the launcher, the sidebar or both, but the last one left on can't be switched off here:
// removing the plugin does that
ColumnLayout {
    id: root

    readonly property bool search: AiSettings.values.search
    readonly property bool chat: AiSettings.values.chat

    // The AI services Ai.qml can ask, offered in the order it lists them so the stored provider id is
    // all the rest of the shell has to know
    readonly property Component providerItem: Component {
        MenuItem {}
    }

    readonly property list<MenuItem> providerItems: Ai.providers.map(p => root.providerItem.createObject(root, {
            text: p.name,
            icon: p.icon,
            value: p.id
        }))

    spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: Tr.tr("Where it shows")
    }

    ToggleRow {
        first: true
        // SEARCH: ai launcher action ask question
        text: Tr.tr("Launcher search")
        subtext: Tr.tr("Ask a question from the launcher with the AI action")
        checked: root.search
        enabled: !root.search || root.chat
        onToggled: AiSettings.values.search = checked
    }

    ToggleRow {
        last: true
        // SEARCH: ai chat sidebar tab conversation
        text: Tr.tr("Sidebar chat")
        subtext: Tr.tr("A chat tab in the sidebar that saves your conversations")
        checked: root.chat
        enabled: !root.chat || root.search
        onToggled: AiSettings.values.chat = checked
    }

    SectionHeader {
        text: Tr.tr("Service")
    }

    SelectRow {
        first: true
        label: Tr.tr("Provider")
        subtext: Tr.tr("Which AI service to ask")
        menuItems: root.providerItems
        active: root.providerItems.find(i => i.value === AiSettings.values.provider) ?? root.providerItems[0]
        fallbackIcon: "smart_toy"
        onSelected: item => AiSettings.values.provider = item.value
    }

    TextFieldRow {
        // SEARCH: token secret openai anthropic
        label: Tr.tr("API key")
        subtext: Ai.provider.key ? Tr.tr("Key for %1").arg(Ai.provider.name) : Tr.tr("%1 needs no key").arg(Ai.provider.name)
        value: AiSettings.values.apiKey
        onEditingFinished: value => AiSettings.values.apiKey = value.trim()
    }

    TextFieldRow {
        label: Tr.tr("Model")
        subtext: Ai.provider.defaultModel ? Tr.tr("Model to ask; empty uses %1").arg(Ai.provider.defaultModel) : Tr.tr("Model to ask, which this provider needs you to name")
        placeholderText: Ai.provider.defaultModel
        value: AiSettings.values.model
        onEditingFinished: value => AiSettings.values.model = value.trim()
    }

    TextFieldRow {
        last: true
        label: Tr.tr("Base URL")
        subtext: Ai.provider.baseUrl ? Tr.tr("Leave empty to use %1's own").arg(Ai.provider.name) : Tr.tr("API endpoint for an OpenAI-compatible service")
        placeholderText: Ai.provider.baseUrl
        value: AiSettings.values.baseUrl
        onEditingFinished: value => AiSettings.values.baseUrl = value.trim()
    }
}
