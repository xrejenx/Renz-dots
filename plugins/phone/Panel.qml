import QtQuick

// The phone's storage, which takes the sidebar over while it is being browsed. The argument it is
// opened with is the phone's id
QtObject {
    readonly property url source: Qt.resolvedUrl("StoragePanel.qml")
}
