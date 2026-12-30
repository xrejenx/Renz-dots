pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// the run itself. runner.py owns the pty and outlives this window, so closing
// the installer mid-install does not kill it -- reopening joins the run again
// through the same events file.
//
// The password comes first. The runner is started when the window opens and asks
// for it at once (phase "auth"); once sudo has it (authok) the choices are shown,
// and Install only says "go". The runner then starts install.sh in the same pty,
// where sudo still remembers the password, so nothing asks for it again. A run
// started with --yes needs no "go": the runner goes straight from the password
// into the install.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/cykler-install"
    readonly property string src: Qt.resolvedUrl("..").toString().replace("file://", "").replace(/\/$/, "")
    // the shell's checkout, which install.sh fetches before it opens this window: the font and the
    // screenshots are the shell's, so they are read from there rather than kept twice
    readonly property string shellDir: Quickshell.env("CAELESTIA_SHELL_DIR") || `${Quickshell.env("HOME")}/novae`
    // what install.sh was given besides --gui, one argument a line
    readonly property var given: (Quickshell.env("CYKLER_INSTALL_ARGS") || "").split("\n").slice(0, -1)

    // "" idle, else the phase the runner last reported
    property string phase: ""
    property string phaseText: ""
    property real progress: 0
    property bool authok: false
    // install.sh has been started: Install was pressed, or the run needs no press (--yes)
    property bool started: false
    // a runner is alive, whatever it is doing
    property bool alive: false
    property bool finished: false
    property int code: -1
    property string reason: ""
    property var warnings: []
    property bool cancelled: false
    // whether anything starts the shell at the next login
    property bool autostarts: false

    // the question on screen, or null
    property var ask: null
    // the last line the pty drew but has not ended
    property string live: ""

    readonly property bool running: root.started && !root.finished
    // the password is being asked for: the card shows it and nothing else can be reached
    readonly property bool askingPassword: root.phase === "auth" && !root.authok && !root.finished
    // the card is up: for the password, for the install, or for how it ended
    readonly property bool cardUp: root.phase !== "" && (root.finished || root.started || !root.authok)
    // it ended well. The card's "installed" sections are shown on this: they must never be
    // left without it, since a binding that gets undefined is refused and leaves them visible
    readonly property bool ok: root.finished && root.code === 0 && !root.cancelled

    // a model rather than an array: appending to it adds one row, where a new array makes the
    // list rebuild itself on every line of a build that prints thousands
    readonly property ListModel log: ListModel {}
    readonly property int logMax: 2000

    signal lineLogged(string text)

    // called once when the window opens: a run still going from an earlier window is joined,
    // otherwise one is started, with the flags install.sh was given (--yes among them)
    function open(): void {
        join.running = true;
    }

    // a fresh runtime dir first: a stale events file would replay last time's run
    function start(args: var): void {
        root.log.clear();
        events.running = false;
        root.finished = false;
        root.cancelled = false;
        root.autostarts = false;
        root.authok = false;
        root.started = false;
        root.alive = false;
        root.code = -1;
        root.reason = "";
        root.progress = 0;
        root.phase = "auth";
        root.phaseText = "Asking for your password";
        // The command goes with the start every time: a Process with no command never
        // exits, so nothing after it (the event feed, the runner) would ever be started
        wipe.command = ["sh", "-c", "rm -rf \"$1\" && mkdir -p \"$1\" && : > \"$1/events.jsonl\"", "sh", root.dir];
        wipe.argsAfter = args;
        wipe.running = true;
    }

    // the events file from the top, followed as it grows
    function follow(): void {
        events.command = ["tail", "-n", "+1", "-f", root.dir + "/events.jsonl"];
        events.running = true;
    }

    function send(msg: var): void {
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" >> \"$2\"", "sh", JSON.stringify(msg), root.dir + "/answers"]);
    }

    // Install: the runner starts install.sh with these flags. Only once, and only while the
    // runner is there to hear it
    function go(args: var): void {
        if (!root.alive || root.started || root.finished)
            return;
        root.send({
            "go": true,
            "args": args
        });
    }

    function answer(value: string): void {
        if (!root.ask)
            return;
        root.send({
            "n": root.ask.n,
            "value": value
        });
        root.ask = null;
    }

    function cancel(): void {
        root.send({
            "cancel": true
        });
    }

    // the window is going away while nothing is installed yet: the runner goes too, rather
    // than keep a password waiting for an Install that never comes
    function stop(): void {
        if (root.alive && !root.finished)
            root.cancel();
    }

    // whether a runner from an earlier window is still going: it writes its pid down, and the
    // run is joined rather than started a second time over it
    Process {
        id: join

        command: ["sh", "-c", "p=$(cat \"$1/runner.pid\" 2>/dev/null) && [ -n \"$p\" ] && kill -0 \"$p\" 2>/dev/null", "sh", root.dir]

        onExited: (code) => {
            if (code === 0) {
                root.alive = true;
                root.follow();
            } else {
                root.start(root.given);
            }
        }
    }

    Process {
        id: wipe

        property var argsAfter: []

        onExited: (code) => {
            if (code !== 0) {
                // said rather than waited out: nothing else would start, and the card would sit
                // on "Asking for your password" with nothing to type into
                root.reason = "The folder " + root.dir + " could not be reset (exit " + code + "). Remove it by hand and open the installer again.";
                root.finished = true;
                return;
            }
            root.follow();
            root.alive = true;
            // -- first: the flags past it are install.sh's, not the runner's
            // NOTE(fork): CYKLER_INSTALLER_DEMO=1 plays back a made-up install instead, for filming
            runner.command = ["python3", "-I", Qt.resolvedUrl(Quickshell.env("CYKLER_INSTALLER_DEMO") === "1" ? "demo-runner.py" : "runner.py").toString().replace("file://", ""), "--src", root.src, "--dir", root.dir, "--"].concat(wipe.argsAfter);
            runner.running = true;
        }
    }

    Process {
        id: runner

        stderr: StdioCollector {
            id: runnerErr
        }

        // the runner writes its own exit event, so landing here with nothing
        // said means it died before it could open the events file at all
        onExited: (code) => {
            root.alive = false;
            if (root.finished || code === 0)
                return;
            const err = runnerErr.text.trim();
            root.code = code;
            root.live = "";
            root.ask = null;
            root.reason = err !== "" ? err.split("\n").pop() : "The install could not be started (exit " + code + ")";
            root.finished = true;
        }
    }

    // one json object a line, appended as the install talks. followed with tail, so each line is
    // read once: reading the whole file again for every line froze the window partway through
    Process {
        id: events

        stdout: SplitParser {
            onRead: (raw) => {
                if (raw.trim() === "")
                    return;
                try {
                    root.take(JSON.parse(raw));
                } catch (e) {
                }
            }
        }
    }

    function take(ev: var): void {
        switch (ev.e) {
        case "phase":
            root.phase = ev.phase;
            root.phaseText = ev.text;
            root.progress = ev.p;
            break;
        case "progress":
            root.progress = ev.p;
            break;
        case "authok":
            root.authok = true;
            break;
        case "go":
            root.started = true;
            break;
        case "line":
            root.log.append({
                "line": ev.text
            });
            // the whole log is in install.log; the window only keeps the end of it
            if (root.log.count > root.logMax)
                root.log.remove(0, root.log.count - root.logMax);
            root.lineLogged(ev.text);
            break;
        case "note":
            if (ev.text === "autostarts")
                root.autostarts = true;
            break;
        case "live":
            root.live = ev.text;
            break;
        case "ask":
            root.ask = ev;
            break;
        case "unask":
        case "answered":
            if (root.ask && root.ask.n === ev.n)
                root.ask = null;
            break;
        case "cancelled":
            root.cancelled = true;
            break;
        case "exit":
            root.finished = true;
            root.alive = false;
            root.code = ev.code;
            root.reason = ev.reason || "";
            root.warnings = ev.warnings || [];
            root.live = "";
            root.ask = null;
            if (ev.code === 0 && !ev.cancelled)
                root.progress = 1;
            break;
        }
    }
}
