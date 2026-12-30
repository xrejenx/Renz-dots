import QtQuick

// Nothing should go on playing with no controls left to stop it
QtObject {
    function stop(): void {
        if (Library.playing)
            Library.togglePlaying();
    }
}
