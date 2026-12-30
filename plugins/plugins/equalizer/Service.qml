import QtQuick

// All the sound goes through the equalizer for as long as the plugin is installed. Stopping hands the
// output back to the device it came from, which it is told to do before the plugin's files go
QtObject {
    function stop(): void {
        Equalizer.installed = false;
    }

    Component.onCompleted: Equalizer.installed = true
}
