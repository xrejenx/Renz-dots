import QtQuick
import Caelestia.I18n

// The settings page, and the two it opens: an app or website's own, and an hour of today's
QtObject {
    readonly property string name: Tr.tr("Screen time")
    readonly property string icon: "hourglass"
    readonly property string description: Tr.tr("Time on screen and battery use by app")
    readonly property string category: "devices"
    readonly property string keywords: "websites sites domains browser firefox history usage"
    readonly property list<url> pages: [Qt.resolvedUrl("ScreenTimePage.qml"), Qt.resolvedUrl("UsageDetailPage.qml"), Qt.resolvedUrl("UsageHourPage.qml")]
}
