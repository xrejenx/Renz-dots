pragma ComponentBehavior: Bound

import QtQuick
import Caelestia
import Caelestia.Config
import qs.components

Item {
    id: root

    required property ScreenState screenState
    readonly property Props props: Props {}

    readonly property bool shouldBeActive: screenState.sidebar && Config.sidebar.enabled
    property real offsetScale: shouldBeActive ? 0 : 1

    visible: offsetScale < 1
    anchors.rightMargin: (-implicitWidth - 5) * offsetScale
    implicitWidth: Tokens.sizes.sidebar.width
    opacity: 1 - offsetScale

    Component.onCompleted: {
        if (!root.screenState.sidebar)
            root.screenState.pluginPanel = "";
    }

    Behavior on offsetScale {
        Anim {}
    }

    // A plugin's panel only takes the card over while the sidebar is up, so closing it puts the
    // tabs back for next time. Also drops one left over from before a reload
    Connections {
        function onSidebarChanged(): void {
            if (!root.screenState.sidebar)
                root.screenState.pluginPanel = "";
        }

        target: root.screenState
    }

    Loader {
        id: content

        // Kept once it has been built. Unloading it when the sidebar closed meant every open
        // built the page again from scratch, on the GUI thread, which stalled the start of the
        // open animation
        property bool built: false
        // Set a turn later: doing it from the load itself re-evaluated the active binding while
        // the Loader was still loading, which Qt reported as a binding loop
        onLoaded: Qt.callLater(() => built = true)

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.leftMargin: Tokens.padding.large
        anchors.margins: CUtils.clamp(anchors.leftMargin - Config.border.thickness, 0, anchors.leftMargin)
        anchors.bottomMargin: 0

        active: built || root.shouldBeActive || root.visible

        sourceComponent: Content {
            // The content itself keeps its normal (unmirrored) layout
            LayoutMirroring.enabled: false
            LayoutMirroring.childrenInherit: true
            implicitWidth: Tokens.sizes.sidebar.width - content.anchors.leftMargin - content.anchors.margins
            props: root.props
            screenState: root.screenState
        }
    }
}
