import QtQuick
import qs.components
// Own singletons last: the implicit import of this directory loses to a shell module exporting the
// same name, and an older file of that name left in an installed shell would be the one this gets
import "."

Item {
    id: root

    property string argument
    property ScreenState screenState

    // Empty until the mount state for that phone is known, so the browser is not built for a storage root
    // that does not exist yet
    readonly property string rootPath: KdeConnect.storageRoot(argument)

    function close(): void {
        screenState.pluginPanel = "";
    }

    Connections {
        // Unmounting or unplugging leaves nothing to browse, so fall back to the tabs
        function onMountsChanged(): void {
            if (root.argument && !KdeConnect.isMounted(root.argument))
                root.close();
        }

        target: KdeConnect
    }

    Loader {
        anchors.fill: parent
        active: root.argument !== "" && root.rootPath !== ""

        sourceComponent: PhoneBrowser {
            deviceId: root.argument
            deviceName: KdeConnect.devices.find(d => d.id === root.argument)?.name ?? ""
            rootPath: root.rootPath
            open: true

            onCloseRequested: root.close()
        }
    }
}
