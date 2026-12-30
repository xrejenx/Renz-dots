import QtQuick
import Caelestia.I18n

// The launcher's ai command. There is only ever the one result, the answer, which AiItem.qml draws
QtObject {
    // Without a command there is nothing to type, which is how the search half is switched off
    readonly property string command: AiSettings.values.search ? "ai" : ""
    readonly property string name: Tr.trCtx("AI search", "launcher action")
    readonly property string icon: "auto_awesome"
    readonly property string description: Tr.tr("Ask a question with the configured AI service")
    readonly property Component item: Component {
        AiItem {}
    }

    function results(search: string): var {
        return [0];
    }
}
