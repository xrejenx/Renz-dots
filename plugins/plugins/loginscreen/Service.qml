import QtQuick
import Caelestia.I18n

QtObject {
    readonly property string progress: {
        if (LoginScreen.state !== "working")
            return "";
        if (LoginScreen.action === "--install")
            return LoginScreen.installed ? Tr.tr("Updating…") : Tr.tr("Installing…");
        return LoginScreen.action === "--remove" ? Tr.tr("Removing…") : Tr.tr("Working…");
    }

    function setUp(): void {
        LoginScreen.setUp();
    }

    function teardown(done: var): void {
        LoginScreen.teardown(done);
    }
}
