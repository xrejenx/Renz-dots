import "installer"
import QtQuick
import Quickshell
import Quickshell.Io

// the graphical installer, opened by ./install.sh --gui. its switches are read
// from install.sh --list-choices, which the terminal asks from too, and go back
// as install.sh's own flags for runner.py to run it with
//
//   qs -p ./installer.qml
ShellRoot {
    id: root

    readonly property string home: Quickshell.env("HOME")

    // what is installed whatever is picked. these are always the same, so they live here
    readonly property var baseChoices: [{
        "required": true,
        "skippedBy": "--install-deps false",
        "icon": "package_2",
        "label": "Dependencies",
        "sub": "Qt, the libraries the plugin links, and the build tools",
        "why": "Required \u2014 the plugin links these at build time"
    }, {
        "required": true,
        "skippedBy": "--repo-only",
        "icon": "deployed_code",
        "label": "Packages outside the repos",
        "sub": "quickshell-git and the icon font (AUR, or COPR and source builds on Fedora), and caelestia-lib and the cli from source",
        "why": "Required \u2014 quickshell is what the shell runs on"
    }, {
        "required": true,
        "icon": "extension",
        "label": "The plugin",
        "sub": "The C++ side: images, audio, config, shaders",
        "why": "Required \u2014 the shell will not start without it"
    }, {
        "required": true,
        "icon": "dashboard",
        "label": "The shell",
        "sub": "The QML: bar, notch, launcher, dashboard, lock",
        "why": "The bar, notch, launcher, dashboard and lock screen"
    }]

    // every choice install.sh offers, in its order (--list-choices): the step it
    // belongs to, and whether it starts on, is there already, comes with the
    // dotfiles, or goes on along with them
    property var offered: []
    property bool loaded: false
    property bool loadFailed: false
    // the ones switched by hand, by step and id; the rest stay as they came
    property var picks: ({})

    function rowsOf(name: string, icons: var, fallback: string): var {
        return root.offered.filter(c => c.step === name).map(c => Object.assign({
                "icon": icons[c.id] ?? fallback
            }, c));
    }

    readonly property var addons: root.rowsOf("addons", root.addonIcons, "add_circle")
    readonly property var choices: root.baseChoices.concat(root.addons)
    // the sky draws the big pieces as planets and the rest as a belt outside
    // them, one step at a time, which is also how the panel on the right is split
    readonly property var featureChoices: root.rowsOf("features", root.featureIcons, "tune")
    readonly property var appChoices: root.rowsOf("apps", root.appIcons, "apps")
    readonly property var componentChoices: root.rowsOf("components", root.componentIcons, "extension")
    readonly property bool dotsOn: root.addons.some(c => c.id === "keybinds" && root.isOn(c))

    readonly property var appIcons: ({
            "atlas": "folder_special",
            "foot": "terminal",
            "nautilus": "folder_open",
            "kitty": "terminal",
            "alacritty": "terminal",
            "codium": "code",
            "pwvucontrol": "volume_up",
            "mpv": "movie",
            "loupe": "image",
            "gnome-text-editor": "edit_note"
        })

    readonly property var componentIcons: ({
            "vscodium": "code",
            "nvim": "edit_document",
            "vim": "edit_note",
            "micro": "edit_note",
            "nano": "edit_note",
            "spotify": "music_note",
            "discord": "forum",
            "todoist": "checklist",
            "uwsm": "settings_applications",
            "sung": "music_note"
        })

    readonly property var addonIcons: ({
            "login-screen": "login",
            "keybinds": "keyboard",
            "sddm-wayland": "login",
            "sddm-auto": "desktop_windows",
            "gtk": "hub",
            "wormhole": "hub"
        })

    readonly property var featureIcons: ({
            "ocr": "text_select_start",
            "qr": "qr_code_scanner",
            "picker": "colorize",
            "brightness": "brightness_6",
            "nightlight": "nightlight",
            "sensors": "thermostat",
            "network": "wifi",
            "web": "cloud",
            "calendar": "event",
            "camera": "videocam",
            "fonts": "font_download",
            "builds": "rocket_launch",
            "updates": "system_update_alt"
        })

    // what install.sh was given besides --gui, one argument a line
    readonly property var given: (Quickshell.env("CYKLER_INSTALL_ARGS") || "").split("\n").slice(0, -1)
    // the one-time anonymous install count, on unless it was switched off on
    // the command line, and only asked about on a machine that has not sent it
    property bool ping: root.given.indexOf("--no-ping") === -1
    property bool pingDue: false

    // an AUR build of the same shell, which has to go first
    property string conflict: ""
    // the desktop this opened on, when it is not Hyprland
    readonly property string desktop: Quickshell.env("XDG_CURRENT_DESKTOP") || ""
    readonly property string elsewhere: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "" : (root.desktop.split(":").pop() || "another desktop")

    // the card is up: the password, the install, or how it ended
    readonly property bool running: Install.cardUp

    // what the sky draws: one body per switch, in the same order, so orbit 0 is
    // the top row. It is the same state read a second way, not a copy of it
    // a section's title, drawn above its first option
    readonly property int groupHeaderHeight: Theme.dp(30)
    readonly property int maxListHeight: root.groupHeaderHeight * 3 + Math.max(root.listHeight(root.choices.length), root.listHeight(root.featureChoices.length), root.listHeight(root.appChoices.length), root.listHeight(root.componentChoices.length))
    // one body a switch, and one a section (named for the section, saying which option is picked)
    readonly property var bodies: root.bodiesOf(root.choices)
    // the belt is the features, until the steps after them have their turn in it
    readonly property var beltChoices: root.step === 2 ? root.appChoices : root.step === 3 ? root.componentChoices : root.featureChoices
    readonly property var beltBodies: root.bodiesOf(root.beltChoices)
    readonly property var allBodies: root.bodies.concat(root.beltBodies)

    function bodyAt(c): int {
        // The row the list draws is a copy (rowsOf builds copies), so identity never matches
        // here: switch rows match by step and id, and a row of a section by the section's
        // name, so a hover always finds the body the sky actually lights for that row
        return root.allBodies.findIndex(b => b.row.step === c.step && (b.row.id === c.id || (c.group && c.group === b.group)));
    }

    // the choice the pointer is on, in either pane, or -1. Pointing at a switch
    // lights its world and pointing at a world lights its switch
    property int focused: -1

    // 0 is the system itself, 1 the features it can do without, 2 the apps to go
    // with it, 3 the optional parts of the dotfiles when those are picked. The
    // sky keeps the system and a belt on screen the whole time; the panel takes
    // them one at a time
    property int step: 0
    readonly property int lastStep: root.dotsOn && root.componentChoices.length > 0 ? 3 : 2
    readonly property var stepChoices: root.step === 0 ? root.choices : root.beltChoices
    // where this step starts in the shared index space the sky uses
    readonly property int stepFrom: root.step === 0 ? 0 : root.choices.length

    // 1 / -1 as a step arrives from the right / left, easing to 0 once it is in.
    // Without it the rows were replaced between frames while the sky took 400ms
    // over the same change, and the two halves disagreed
    property real swap

    readonly property int rowHeight: Theme.dp(46)
    readonly property int rowGap: Theme.dp(3)

    // the window is one size, so the shorter step is padded out to the taller
    // one rather than the whole thing resizing underneath the pointer
    function listHeight(n: int): int {
        return n <= 0 ? 0 : n * root.rowHeight + (n - 1) * root.rowGap;
    }

    function goTo(next: int): void {
        if (next === root.step)
            return;
        root.focused = -1;
        root.swap = next > root.step ? 1 : -1;
        root.step = next;
        listFlick.contentY = 0;
        swapAnim.restart();
    }

    function continueInstall(): void {
        if (root.running || !root.loaded)
            return;
        if (root.step < root.lastStep)
            root.goTo(root.step + 1);
        else
            root.install();
    }


    // whether this one is settled already, by what is there or by the dotfiles
    function settled(c): bool {
        return c.installed === true || c.withDots === true && root.dotsOn;
    }

    // a required piece has no switch at all: it is not a choice, and the
    // install says so when it reaches it. An option of a section is never locked: see radioDisabled
    function locked(c): bool {
        return c.required === true || !c.group && root.settled(c);
    }

    // shown unless it needs another row that is off: the login screen's options
    function shown(c): bool {
        if (!c.needs)
            return true;
        const need = root.rowOf(c.step, c.needs);
        return !!need && root.isOn(need);
    }

    function rowOf(step: string, id: string): var {
        return root.offered.find(r => r.step === step && r.id === id) ?? null;
    }

    function groupRows(c): var {
        return root.offered.filter(r => r.step === c.step && r.group === c.group);
    }

    // an option that is there already is the section's choice, come what may, so the others cannot be picked
    function radioDisabled(c): bool {
        return !root.settled(c) && root.groupRows(c).some(r => root.settled(r));
    }

    function isOn(c): bool {
        // the four required pieces have no switch and no "on" of their own: they are always on
        if (root.settled(c) || c.required === true)
            return true;
        const pick = root.picks[c.step + "/" + c.id];
        if (pick !== undefined)
            return pick;
        // a bool every time: undefined here is refused by every bool it is bound to
        return !!(c.on || c.auto && root.dotsOn);
    }

    // a switch turns over; an option of a section comes on and the others in it go off
    function toggle(c): void {
        if (c.required === true || root.settled(c))
            return;
        if (c.group) {
            if (root.radioDisabled(c) || root.isOn(c))
                return;
            const next = {};
            for (const r of root.groupRows(c))
                // by name, not by object: groupRows returns the rows as they were parsed,
                // while this is the copy the window drew, so r === c is never true and a
                // click turned every option of the section off, the clicked one included
                next[r.step + "/" + r.id] = r.step === c.step && r.id === c.id;
            root.picks = Object.assign({}, root.picks, next);
            return;
        }
        root.picks = Object.assign({}, root.picks, {
            [c.step + "/" + c.id]: !root.isOn(c)
        });
    }

    // a section's world, clicked in the sky, turns to its next option
    function cycleGroup(group: string, step: string): void {
        const rows = root.groupRows({
            "step": step,
            "group": group
        }).filter(r => root.shown(r) && !root.radioDisabled(r));
        if (rows.length < 2)
            return;
        const next = rows[(rows.findIndex(r => root.isOn(r)) + 1 + rows.length) % rows.length];
        if (next && !root.isOn(next))
            root.toggle(next);
    }

    function subOf(c): string {
        if (c.skippedBy && (" " + root.given.join(" ") + " ").replace("=", " ").indexOf(" " + c.skippedBy + " ") !== -1)
            return "Skipped, since install.sh was given " + c.skippedBy;
        if (c.required)
            return c.why ?? c.sub;
        if (c.installed)
            return "Already installed";
        if (root.settled(c))
            return "Comes with the dotfiles";
        return c.sub;
    }

    // what the sky draws: one body a switch, and one a section, named for the section and
    // saying which option is picked. It is the same state read a second way, not a copy of it
    function bodiesOf(list: var): var {
        const out = [];
        const seen = ({});
        for (const c of list) {
            if (!root.shown(c))
                continue;
            if (c.group) {
                if (seen[c.group])
                    continue;
                seen[c.group] = true;
                const rows = root.groupRows(c);
                const pick = rows.find(r => root.isOn(r)) ?? c;
                out.push({
                    "label": c.title,
                    "sub": pick.label,
                    "icon": pick.icon,
                    "on": true,
                    "locked": rows.every(r => root.radioDisabled(r) || root.settled(r)),
                    "required": false,
                    "row": pick,
                    "group": c.group
                });
            } else {
                out.push({
                    "label": c.label,
                    "sub": root.subOf(c),
                    "icon": c.icon,
                    "on": root.isOn(c),
                    "locked": root.locked(c),
                    "required": c.required === true,
                    "row": c,
                    "group": ""
                });
            }
        }
        return out;
    }

    // the switches and the picked options as install.sh's own flags. They go after whatever the
    // command line said and settle all of it again, so they are what counts and anything else
    // (--repo-only, --shell-dir and friends) rides along
    function install(): void {
        if (!root.loaded || !Install.authok)
            return;
        // an option already there is still passed: it says which of its section was picked
        const on = list => list.filter(c => root.isOn(c) && (c.group || !root.locked(c))).map(c => c.id).join(",");
        const flags = [];
        const wayland = root.rowOf("addons", "sddm-wayland");
        if (wayland && root.shown(wayland))
            flags.push(root.isOn(wayland) ? "--sddm-wayland" : "--sddm-x11");
        const output = root.addons.find(c => c.group === "sddm-output" && c.id !== "sddm-auto" && root.isOn(c) && root.shown(c));
        if (output)
            flags.push("--sddm-output", output.id);
        const portal = root.addons.find(c => c.group === "portals" && root.isOn(c));
        flags.push("--portals", portal ? portal.id : "gtk");
        const out = root.given.concat(["--without", "all", "--with", on(root.addons.filter(c => !c.group && !c.needs)), "--features", on(root.featureChoices), "--apps", on(root.appChoices), "--components", root.dotsOn ? on(root.componentChoices) : ""], flags);
        out.push(root.ping ? "--ping" : "--no-ping");
        Install.go(out);
    }

    // the shell starts the way the session would start it
    function leave(start: bool): void {
        if (start && root.elsewhere !== "") {
            Quickshell.execDetached(["sh", "-c", "loginctl terminate-session \"${XDG_SESSION_ID:-auto}\""]);
            return;
        }
        if (start)
            Quickshell.execDetached(["caelestia", "shell", "start", "-d"]);
        Qt.quit();
    }

    // the run outlives the window, but a question waits for an answer
    function windowClosed(): void {
        if (Install.running)
            Quickshell.execDetached(["sh", "-c", "command -v notify-send >/dev/null && notify-send -a Caelestia \"$1\" \"$2\"", "sh", "Caelestia is still installing", "Open the installer again (./install.sh --gui) to see it. If it asks something, it waits there for your answer."]);
        else
            Install.stop();
        Qt.quit();
    }

    // the password is asked for as soon as the window opens
    Component.onCompleted: Install.open()

    NumberAnimation {
        id: swapAnim

        target: root
        property: "swap"
        to: 0
        duration: 320
        easing.type: Easing.OutCubic
    }

    // everything install.sh asks, started off by the flags it was given
    Process {
        running: true
        command: ["bash", Install.src + "/install.sh"].concat(root.given, ["--list-choices"])

        stdout: StdioCollector {
            onStreamFinished: {
                const rows = this.text.split("\n").map(l => l.split("\t"));
                // kind is switch or radio; a radio option belongs to a section (group, named by
                // title) with exactly one of it on; needs names the row that must be on for this one to show
                root.offered = rows.filter(f => f.length === 12).map(f => ({
                            "step": f[0],
                            "id": f[1],
                            "label": f[2],
                            "sub": f[3],
                            "on": f[4] === "1",
                            "installed": f[5] === "1",
                            "withDots": f[6] === "1",
                            "auto": f[7] === "1",
                            "kind": f[8],
                            "group": f[9],
                            "title": f[10],
                            "needs": f[11]
                        }));
                root.conflict = rows.filter(f => f[0] === "conflict").map(f => f[1]).join(" and ");
                root.pingDue = rows.some(f => f[0] === "ping");
                root.loaded = root.offered.length > 0;
                root.loadFailed = !root.loaded;
            }
        }
    }

    FloatingWindow {
        id: win

        readonly property int screenHeight: win.screen ? win.screen.height : 1080
        readonly property int maxHeight: Math.max(Theme.dp(420), win.screenHeight - Theme.dp(80))
        readonly property int naturalHeight: header.implicitHeight + Theme.dp(6) + root.maxListHeight + Theme.dp(6) + Theme.dp(64) + Theme.dp(64)

        title: "Install novae"
        implicitHeight: Math.min(win.naturalHeight, win.maxHeight)
        implicitWidth: Math.max(side.width + Theme.dp(44), Math.min(side.width + Theme.dp(44) + Math.round((win.implicitHeight - Theme.dp(32) - sky.footHeight) * 16 / 9), (win.screen ? win.screen.width : 1920) - Theme.dp(80)))
        // one size: Hyprland floats a window that cannot be resized
        minimumSize: Qt.size(win.implicitWidth, win.implicitHeight)
        maximumSize: Qt.size(win.implicitWidth, win.implicitHeight)
        color: Theme.bg
        onClosed: root.windowClosed()

        FontLoader {
            source: `file://${Install.shellDir}/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf`
        }

        Orrery {
            id: sky

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: side.left
            anchors.margins: Theme.dp(16)
            anchors.leftMargin: Theme.dp(28)
            anchors.rightMargin: Theme.dp(4)
            bodies: root.bodies
            belt: root.beltBodies
            // the belt starts where the planets end IN allBodies: a section is one body, so
            // that is bodies.length, not the row count (which was one more, and every belt
            // hover and highlight landed on the body one before the one pointed at)
            beltFrom: root.bodies.length
            stage: Math.min(root.step, 1)
            beltTitle: root.step === 2 ? "Apps" : root.step === 3 ? "Dotfiles extras" : "Features"
            focused: root.focused
            installing: Install.running
            failed: Install.finished && !Install.ok
            progress: Install.progress
            phaseText: Install.finished && !Install.ok ? (Install.cancelled ? "Stopped" : "That did not finish") : Install.phaseText
            onBodyEntered: i => root.focused = i
            onBodyExited: i => {
                if (root.focused === i)
                    root.focused = -1;
            }
            onBodyToggled: i => {
                const b = root.allBodies[i];
                if (!b)
                    return;
                if (b.group)
                    root.cycleGroup(b.group, b.row.step);
                else if (!root.locked(b.row))
                    root.toggle(b.row);
            }
        }

        Item {
            id: side

            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Theme.dp(470)
            focus: true
            Keys.onEscapePressed: {
                if (root.running)
                    card.dismiss();
                else if (root.step > 0)
                    root.goTo(root.step - 1);
                else
                    Qt.quit();
            }
            Keys.onReturnPressed: root.continueInstall()
            Keys.onEnterPressed: root.continueInstall()
            Keys.onSpacePressed: root.continueInstall()

            // a taste of the shell: the whole window goes light or dark
            IconButton {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Theme.dp(28)
                z: 1
                icon: Theme.isLight ? "dark_mode" : "light_mode"
                tooltip: Theme.isLight ? "Dark mode" : "Light mode"
                onClicked: Theme.mode = Theme.isLight ? "dark" : "light"
            }

            // the choices, until Install
            Item {
                id: welcome

                anchors.fill: parent
                anchors.margins: Theme.dp(32)
                opacity: root.running ? 0 : 1
                visible: opacity > 0
                enabled: !root.running

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.durShort
                    }
                }

                Column {
                    id: header

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: Theme.dp(6)

                    Row {
                        spacing: Theme.dp(14)

                        Logo {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theme.dp(46)
                            height: Theme.dp(46)
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "novae"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontHeadlineLg
                            font.variableAxes: Theme.axes(Theme.fontHeadlineLg, 560, 0)
                            font.weight: Font.DemiBold
                        }
                    }

                    Item {
                        width: 1
                        height: Theme.dp(4)
                    }

                    Text {
                        width: parent.width
                        // only a real warning earns room here now; the rows and the
                        // sky say what the install puts on without being told
                        text: root.loadFailed ? "Could not read the choices from install.sh. Run ./install.sh --terminal to see why." : root.conflict !== "" ? root.conflict + " is installed and provides the same shell. The installer removes it first, and asks before it does." : ""
                        visible: text !== ""
                        color: Theme.error
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontBodyMd
                        lineHeight: 1.35
                        wrapMode: Text.WordWrap
                    }

                    Item {
                        width: 1
                        height: Theme.dp(8)
                    }
                }

                Flickable {
                    id: listFlick

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: header.bottom
                    anchors.topMargin: Theme.dp(6)
                    anchors.bottom: footer.top
                    anchors.bottomMargin: Theme.dp(6)
                    contentWidth: width
                    contentHeight: rowsColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: rowsColumn

                        width: listFlick.width
                        // tight enough that the rows read as one group, not five tiles
                        spacing: root.rowGap
                        opacity: 1 - Math.abs(root.swap)
                        transform: Translate {
                            x: root.swap * Theme.dp(30)
                        }

                Repeater {
                    model: root.stepChoices

                    Rectangle {
                        id: row

                        required property var modelData
                        required property int index
                        readonly property bool locked: root.locked(modelData)
                        // its place in the sky, which both steps share
                        readonly property int at: root.bodyAt(row.modelData)
                        // a section's title rides on its first option
                        readonly property int headerHeight: row.modelData.group && (row.index === 0 || root.stepChoices[row.index - 1].group !== row.modelData.group) ? root.groupHeaderHeight : 0
                        visible: root.shown(row.modelData)

                        readonly property int tight: Theme.dp(6)
                        readonly property int round: Theme.dp(20)

                        width: parent.width
                        height: root.rowHeight + row.headerHeight
                        // only the group's outer corners are rounded: every row
                        // taking all four made the strip read as loose tiles
                        topLeftRadius: index === 0 ? round : tight
                        topRightRadius: index === 0 ? round : tight
                        bottomLeftRadius: index === root.stepChoices.length - 1 ? round : tight
                        bottomRightRadius: index === root.stepChoices.length - 1 ? round : tight
                        color: root.focused === row.at ? Theme.bgHigh : Theme.bgTile
                        opacity: 1

                        MouseArea {
                            id: rowArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: row.locked ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onEntered: root.focused = row.at
                            onExited: {
                                if (root.focused === row.at)
                                    root.focused = -1;
                            }
                            onClicked: {
                                if (!row.locked)
                                    root.toggle(row.modelData);
                            }
                        }

                        // every row wears its own world, drawn the way the sky draws
                        // it, so the two panes read as one thing seen twice
                        Rectangle {
                            id: rowIcon

                            readonly property bool on: root.isOn(row.modelData)

                            anchors.left: parent.left
                            anchors.leftMargin: Theme.dp(12)
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: row.headerHeight / 2
                            width: Theme.dp(28)
                            height: Theme.dp(28)
                            radius: width / 2
                            color: rowIcon.on ? Theme.accent : Theme.alpha(Theme.bgHigh, 0.95)
                            border.width: rowIcon.on ? 0 : Theme.dp(1.5)
                            border.color: Theme.alpha(Theme.outline, 0.9)

                            Icon {
                                anchors.centerIn: parent
                                name: row.modelData.icon
                                size: Theme.dp(17)
                                fill: rowIcon.on ? 1 : 0
                                color: rowIcon.on ? Theme.onAccent : Theme.subtextDim
                            }
                        }

                        Column {
                            anchors.left: rowIcon.right
                            anchors.leftMargin: Theme.dp(14)
                            anchors.right: row.locked ? sw.left : rowSwitch.left
                            anchors.rightMargin: Theme.dp(12)
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: row.headerHeight / 2
                            spacing: Theme.dp(2)

                            Text {
                                text: row.modelData.label
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontBodyLg
                                font.variableAxes: Theme.axes(Theme.fontBodyLg, 480, 0)
                            }

                            Text {
                                width: parent.width
                                text: root.subOf(row.modelData)
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontBodySm
                                elide: Text.ElideRight
                            }
                        }

                        // a required piece is not a choice, so it gets no switch at
                        // all: a disabled one still reads as something you could
                        // have had, which is the wrong thing to say. An app that is
                        // already there has nothing left to switch either
                        Icon {
                            id: sw

                            anchors.right: parent.right
                            anchors.rightMargin: Theme.dp(22)
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: row.headerHeight / 2
                            visible: row.locked
                            name: row.modelData.required === true ? "lock" : "check"
                            size: Theme.dp(18)
                            color: Theme.subtextDim
                        }

                        // a section's title, above its first option
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.dp(16)
                            anchors.top: parent.top
                            anchors.topMargin: Theme.dp(8)
                            width: parent.width - Theme.dp(32)
                            text: row.modelData.title ?? ""
                            visible: row.headerHeight > 0
                            elide: Text.ElideRight
                            color: Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontBodySm
                            font.variableAxes: Theme.axes(Theme.fontBodySm, 560, 0)
                        }

                        Radio {
                            id: rowRadio

                            anchors.right: parent.right
                            anchors.rightMargin: Theme.dp(22)
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: row.headerHeight / 2
                            visible: !row.locked && !!row.modelData.group
                            checked: root.isOn(row.modelData)
                            disabled: root.radioDisabled(row.modelData)
                            onToggled: root.toggle(row.modelData)
                        }

                        Switch {
                            id: rowSwitch

                            anchors.right: parent.right
                            anchors.rightMargin: Theme.dp(16)
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: row.headerHeight / 2
                            visible: !row.locked && !row.modelData.group
                            checked: root.isOn(row.modelData)
                            onToggled: root.toggle(row.modelData)
                        }
                    }
                }
                }
                }

                Item {
                    id: footer

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: Theme.dp(64)

                    // The one-time install count, at the end where Install is. Ticked by default;
                    // switching it off passes --no-ping down to install.sh
                    Item {
                        id: pingRow

                        readonly property string label: "Send a one-time anonymous ping to count total installs (no IP or system data stored)"

                        anchors.left: parent.left
                        anchors.right: installActions.left
                        anchors.rightMargin: Theme.dp(16)
                        anchors.verticalCenter: parent.verticalCenter
                        height: Math.max(Theme.dp(40), pingLabel.implicitHeight)
                        visible: root.pingDue && root.step === root.lastStep

                        Icon {
                            id: pingCheck

                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            name: root.ping ? "check_box" : "check_box_outline_blank"
                            size: Theme.dp(20)
                            fill: root.ping ? 1 : 0
                            color: root.ping ? Theme.accent : Theme.subtextDim
                        }

                        Text {
                            id: pingLabel

                            anchors.left: pingCheck.right
                            anchors.leftMargin: Theme.dp(10)
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: pingRow.label
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontBodySm
                            wrapMode: Text.WordWrap
                            lineHeight: 1.25
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.ping = !root.ping
                        }
                    }

                    Row {
                        id: installActions

                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        spacing: Theme.dp(8)

                        Button {
                            text: root.step === 0 ? "Quit" : "Back"
                            variant: "text"
                            onClicked: {
                                if (root.step === 0)
                                    Qt.quit();
                                else
                                    root.goTo(root.step - 1);
                            }
                        }

                        Button {
                            text: root.step < root.lastStep ? "Next" : "Install"
                            variant: "filled"
                            icon: root.step < root.lastStep ? "arrow_forward" : "download"
                            disabled: !root.loaded
                            onClicked: root.continueInstall()
                        }
                    }
                }
            }

            // from the password on
            InstallCard {
                id: card

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                shown: root.running
                elsewhere: root.elsewhere
                onLeave: start => root.leave(start)
            }
        }
    }
}
