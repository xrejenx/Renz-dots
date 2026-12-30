pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Polkit
import qs.components.containers
import qs.services

// Registers the shell as the session's polkit authentication agent, so anything that asks for a
// password to do something privileged gets the shell's own prompt (see Content.qml) instead of
// whatever dialog the desktop would otherwise put up.
//
// polkit allows one agent per session, so whichever agent registers first is the one that is
// asked: polkit-gnome, hyprpolkitagent and the like have to be turned off for this one to take
// over. While one of them is running this one is not created at all, so the refusal Quickshell
// logs for a taken session is not produced on every start (see the look for them below); once
// they are gone it is created. An agent that is not on the list is still handled by retrying the
// registration - quickly at first, since at login this is a race with whatever else the session
// starts, then slowly while another agent keeps the session.
Scope {
    id: root

    // Where the prompt goes. Fixed when the request arrives, so it does not jump to another
    // screen if focus moves while it is up
    property ShellScreen promptScreen

    readonly property ShellScreen focusedScreen: Screens.screens.find(s => Hypr.monitorFor(s) === Hypr.focusedMonitor) ?? Screens.screens[0]

    // Built through a loader so the retry below can throw away the refused one and ask again
    readonly property var agent: agentLoader.item

    // NOTE(fork): polkit does not say who the session's agent is, but the usual others
    // (hyprpolkitagent and the GNOME, KDE, MATE, LXQt, XFCE, Cinnamon and Deepin agents) are
    // separate processes, so they are looked for by name while this one holds no session, and the
    // agent is only created once they are gone
    property bool otherAgentRunning
    // Whether the first look has been answered, or given up on because pgrep is missing: the agent
    // is not created before then, so a session that is already taken is not asked for at all
    property bool otherAgentChecked
    // Whether the look can be run at all
    property bool otherAgentLookWorks: true
    // Toggled by the retry below to throw away a refused agent and ask again; the loader's `active`
    // is bound, so it cannot be assigned to directly
    property bool agentWanted: true

    // Whether there is a request to answer right now
    readonly property bool active: root.agent?.isActive ?? false

    // NOTE(fork): the window is held up for a moment after the request is over, so the panel can
    // collapse back into the notch instead of blinking out of existence with it (see Content.qml).
    // Nothing can be typed into it in that moment: the keyboard goes back the instant the request
    // does, and the panel has no flow left to submit to.
    property bool shown

    onActiveChanged: {
        if (root.active) {
            closeTimer.stop();
            root.shown = true;
        } else if (root.shown) {
            closeTimer.restart();
        }
    }

    Timer {
        id: closeTimer

        // Long enough for the panel's own close animation (Anim.DefaultSpatial) to finish
        interval: 600
        onTriggered: root.shown = false
    }

    Loader {
        id: agentLoader

        // Only once it is known whether the session is taken, and while nobody else holds it - except
        // that an agent that did register is kept, whoever starts up after it
        active: root.agentWanted && root.otherAgentChecked && (!root.otherAgentRunning || root.agent?.isRegistered === true)

        sourceComponent: PolkitAgent {
            path: "/org/caelestia/PolkitAgent"

            onAuthenticationRequestStarted: root.promptScreen = root.focusedScreen
        }
    }

    LazyLoader {
        active: root.shown

        StyledWindow {
            id: window

            name: "polkit"
            screen: root.promptScreen ?? root.focusedScreen

            visible: true
            implicitWidth: screen.width
            implicitHeight: screen.height
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            // Holds the keyboard for as long as the prompt is up, so what gets typed into it cannot
            // reach anything underneath, and the shell's own keybinds stay out of the way
            WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            Content {
                anchors.fill: parent

                screen: window.screen
                flow: root.agent?.flow ?? null
            }
        }
    }

    // NOTE(fork): the notch steps aside while the prompt is up, since the prompt is drawn where the
    // notch would be (see modules/polkit/Content.qml) and the two would otherwise sit on top of
    // each other
    Binding {
        target: NotchIsland
        property: "authActive"
        value: root.shown
    }

    LoggingCategory {
        id: lc

        name: "caelestia.qml.modules.polkit"
        defaultLogLevel: LoggingCategory.Warning
    }

    // The look for the agents on the list, by the name they are run under. pgrep leaves itself out,
    // exits 0 when it found one and 1 when it did not; run through sh so a missing pgrep is a clean
    // exit rather than a failed start
    Process {
        id: otherAgentProcess

        command: ["sh", "-c", "exec pgrep -f '^[^ ]*/?(hyprpolkitagent|polkit-gnome-authentication-agent-1|polkit-kde-authentication-agent-1|polkit-mate-authentication-agent-1|mate-polkit|lxqt-policykit-agent|xfce-polkit|polkit-cinnamon-authentication-agent-1|polkit-dde-authentication-agent-1)([[:space:]]|$)'"]

        onExited: (exitCode) => {
            // 127 is sh's "not found"
            root.otherAgentLookWorks = exitCode < 126;
            root.otherAgentRunning = exitCode === 0;
            root.otherAgentChecked = true;
        }
    }

    Timer {
        id: otherAgentTimer

        // Often for the first minute, since the session's own agents start around the same time as
        // the shell, then slowly while one of them keeps the session
        readonly property int fastChecks: 12

        property int checks

        interval: checks < fastChecks ? 5000 : 15000
        running: root.otherAgentLookWorks && root.agent?.isRegistered !== true
        triggeredOnStart: true

        onTriggered: {
            ++checks;
            if (!otherAgentProcess.running)
                otherAgentProcess.running = true;
        }
    }

    // pgrep is part of the base install everywhere, but the prompt must not depend on it: when a
    // look is not answered in time, the agent is created regardless and the retry below takes over
    Timer {
        id: otherAgentTimeout

        interval: 5000
        running: !root.otherAgentChecked

        onTriggered: {
            root.otherAgentChecked = true;
            root.otherAgentLookWorks = false;
        }
    }

    // An agent that is not on the list above is the usual reason a registration is still refused,
    // and it is normally only a startup race, so ask again every 10s for the first minute. After
    // that it is somebody else's agent holding the session for as long as it runs, and polkit will
    // not let this one in until it goes: keep asking, slowly, so the prompt comes back here when
    // it does rather than the session being left with no agent at all. A request in flight means
    // it did register, so the retry waits rather than pulling the agent out from under it
    Timer {
        id: retryTimer

        readonly property int fastAttempts: 6

        property int attempts

        interval: attempts < fastAttempts ? 10000 : 60000
        repeat: true
        running: root.agent !== null && !root.agent.isRegistered && !root.active

        onTriggered: {
            // Says so once, rather than on every attempt for the rest of the session
            if (++attempts === fastAttempts + 1)
                console.warn(lc, "Polkit agent could not register - another authentication agent holds this session");

            // Later, so that the two changes are not merged into one
            root.agentWanted = false;
            Qt.callLater(() => root.agentWanted = true);
        }
    }

    Connections {
        function onIsRegisteredChanged(): void {
            if (root.agent?.isRegistered)
                retryTimer.attempts = 0;
        }

        target: root.agent
    }
}
