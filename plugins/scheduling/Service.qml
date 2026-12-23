import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string progress: Scheduling.state !== "working" ? "" : Scheduling.action === "--remove" ? Tr.tr("Removing…") : Tr.tr("Installing…")

    function setUp(): void {
        Scheduling.setUp();
    }

    function teardown(done: var): void {
        Scheduling.teardown(done);
    }
}
