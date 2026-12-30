import QtQuick
import Quickshell.Services.Pipewire

// While the PipeWire equalizer is on, the default output is its filter chain. This tells the shell's
// audio controls which nodes those are, and which device the sound really comes out of
QtObject {
    readonly property bool waiting: Equalizer.enabled && !Equalizer.available
    readonly property PwNode device: Equalizer.sinkByName(Equalizer.previousSink)

    function isInternal(node: PwNode): bool {
        return Equalizer.isInternalNode(node);
    }

    // True if it has taken the device, so the default output is to be left alone
    function choose(node: PwNode): bool {
        return Equalizer.chooseOutput(node);
    }
}
