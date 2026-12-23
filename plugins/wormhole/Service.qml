import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string progress: {
        if (Wormhole.state !== "working")
            return "";
        if (Wormhole.action === "--install")
            return Tr.tr("Installing…");
        return Wormhole.action === "--remove" ? Tr.tr("Removing…") : Tr.tr("Working…");
    }

    function setUp(): void {
        Wormhole.setUp();
    }

    function teardown(done: var): void {
        Wormhole.teardown(done);
    }
}
