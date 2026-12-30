<h1 align=center>Renz-dots</h1>

<div align=center>

A Hyprland desktop in one repository: the shell (a Quickshell desktop with a C++ plugin), the
`caelestia` command, the library they share, the add-ons, the Hyprland config with a key for every
shell feature, and the configs and themes for your other apps that follow the shell's colours.

</div>

Renz-dots gathers what used to be five repositories: the dotfiles (novae-dotfiles) at the root, and
[the shell](https://github.com/xrejenx/Renz-dots/tree/main/shell),
[caelestia-lib](https://github.com/xrejenx/Renz-dots/tree/main/lib),
[the cli](https://github.com/xrejenx/Renz-dots/tree/main/cli) and
[the plugins](https://github.com/xrejenx/Renz-dots/tree/main/plugins) in a folder each. It descends
from [novae-dots](https://github.com/novae-dots), a fork of
[caelestia-dots/caelestia](https://github.com/caelestia-dots/caelestia). Nothing in here is tied to
one machine: monitors, your own keybinds and the shell's settings live in `~/.config/caelestia/`,
which installs and updates never touch.

> **Note:** The project is called Renz, but the names inside it are deliberately unchanged: the
> command is `caelestia`, the shell's QML modules are `Caelestia.*`, the config, state and data
> directories are `~/.config/caelestia`, `~/.local/state/caelestia` and `~/.local/share/novae`, and
> the checkout that an install from before the monorepo keeps is `~/novae`. Configs, scripts and
> plugins written against them rely on these names, so please do not rename them.

| Folder | What it is |
|---|---|
| The root | The dotfiles: `install.sh` and the installer window (`installer.qml`, `installer/`), `bootstrap.sh`, `install-deps.sh`, [`manifest.toml`](manifest.toml), `hypr/`, and one folder per themed app |
| [`shell/`](shell/README.md) | The shell itself: QML, plus the C++ plugin in `shell/plugin/` that the library is built into |
| [`lib/`](lib/README.md) | caelestia-lib, the C++ library the cli and the shell's plugin are built on |
| [`cli/`](cli/README.md) | The `caelestia` command, which deploys, updates and configures these dotfiles and starts and stops the shell (C++ with ftxui) |
| [`plugins/`](plugins/README.md) | Add-ons outside the shell: `plugins/plugins/<name>/` is each plugin, `plugins/sddm/` the login screen's theme and its installer |

## Installation

**Supported systems:** Arch Linux and its derivatives (CachyOS, EndeavourOS and the rest of the Arch
family) and Fedora 45 or newer, running Hyprland on Wayland.

```sh
curl -fsSL https://raw.githubusercontent.com/xrejenx/Renz-dots/main/bootstrap.sh | bash
```

That clones this repository into `./Renz-dots` and runs `install.sh` from it, which:

1. asks what you want, all at once, before it changes anything,
2. installs the dependencies with `install-deps.sh`, which also builds caelestia-lib and the cli
   from `lib/` and `cli/` of this checkout,
3. builds and installs the shell from `shell/`,
4. installs the apps you picked, and
5. installs the add-ons you picked, such as these dotfiles, through `caelestia install`.

Pass flags through after `--`, e.g. `curl -fsSL .../bootstrap.sh | bash -s -- -y`, or clone and run it
by hand:

```sh
git clone https://github.com/xrejenx/Renz-dots.git
cd Renz-dots
./install.sh
```

> **Important:** If you installed `caelestia-shell` or `caelestia-shell-git` from the AUR, the
> installer asks to remove it first: the shell built here installs the same files. The same goes for
> `caelestia-cli`, `caelestia-cli-git`, `caelestia-lib` and `caelestia-lib-git`, which the lib and cli
> built here replace.

### The installer

The installer has a window and a terminal version. Both read their questions from the same list and
start from the same answers, so the same choices install the same things:

| Command | What you get |
|---|---|
| `./install.sh` | The window where one can open, this terminal otherwise |
| `./install.sh --gui` | Always the window |
| `./install.sh --terminal` | Always this terminal |

The window takes you through four pages, and asks for your password when the install begins.
The terminal asks the same choices one page at a time.

| Page | What it asks | Starts on |
|---|---|---|
| 1. Your system | The SDDM login screen, the dotfiles, and the desktop portals: GTK, or Wormhole — one of the two | The dotfiles, on an account with no Hyprland config of its own; the portals on GTK, or Wormhole where it already answers |
| 2. Features | The optional dependencies, a feature at a time | All of them |
| 3. Apps | One app a category — a terminal, a browser, an editor, a file manager, a volume control — plus a few with no key of their own, and any app already installed that could answer a key, shown as a choice | What answers each key today, else what the keybinds would bring |
| 4. Dotfiles extras | The optional parts of the dotfiles, when those are picked | The ones you already have |

**Your system.** The dependencies, the packages outside the repos (quickshell and the icon font),
the plugin and the shell are always installed and have no switch. Around them:

- **SDDM login screen.** Installs sddm and the [login theme](plugins/sddm/README.md) in your colours.
- **Dotfiles and keybinds.** These dotfiles, through `caelestia install`: the Hyprland config with a
  key for every shell feature, a terminal and the app themes. What it replaces in `~/.config` is
  backed up to `~/.local/state/caelestia/backups` first.
- **Desktop portals.** One of two: **GTK**, the stock `xdg-desktop-portal-gtk` dialogs the dotfiles
  bring (file pickers, app choosers, permissions), or **Wormhole**, which builds AstraSuite's
  Material 3 portal dialogs from source into `~/.local` and selects them. Whatever answers today
  starts picked, and picking GTK puts the stock dialogs back where Wormhole answers.

**Features.** The dependencies the shell can do without, each with its own switch, including screen
OCR, the QR and barcode scanner, the colour picker, brightness control, night light, sensors, the
network widget, weather, calendar events, camera alerts, extra fonts, the build watcher and the
system updater. `./install-deps.sh --list-features` lists the ones your system offers with their
packages.

**Apps.** One app a category, each a radio: the *Terminal*, the *Browser*, the *Editor*, the *File
manager* (Atlas, which comes from the AUR on Arch and is built from its release on Fedora) and the
*Volume control* (pwvucontrol, or pavucontrol on Fedora). An app already on the machine that could
answer a category's key — Kitty, Brave, Thunar, Dolphin — is a choice too, marked installed, and
what answers today starts picked; on Arch, picking another replaces the one there, by the package
it arrived under. The rest are switches: VSCodium, btop, mpv, Loupe and GNOME Text Editor.

**Dotfiles extras.** Switches for VSCodium, Spotify (themed with Spicetify), Discord (Equibop),
Todoist, uwsm (Hyprland as a systemd session) and Sung (a native YouTube Music player, installed
under `~/.local`). The CLI editor is not asked here: the manifest's `cli_editor` group carries it,
and the cli's own configure page changes it.

After the pages come the yes or no questions, only where they apply: removing a conflicting package,
moving your own Hyprland config aside, turning off another password prompt or notification daemon
that would hide the shell's, and the anonymous install count. A flag from the table below answers its
question ahead of time.

**Starting the shell.** A successful install applies `autostartup.sh` itself, so the shell starts
whenever Hyprland starts and a reboot brings the desktop up on its own — no `caelestia shell start`
by hand. It only edits your Hyprland config: a marked `hl.on` handler in `hyprland.lua`, or
`exec-once` in a plain `hyprland.conf`, whichever you keep — and it is idempotent, so running it
again never adds a second one. Run `./autostartup.sh` by hand anytime, `--remove` takes it out, and
`--status` says whether it is set.

The window is drawn by `quickshell`. On a fresh Arch install with no desktop yet, run from the text
console, the installer offers to put in Hyprland and quickshell and start a bare session with only the
window in it (`--gui` does this without asking); the session ends when the window closes. On Fedora,
the installer first puts in `quickshell-git` from the `errornointernet/quickshell` COPR and the
Material Symbols icon font, then opens the window. Over ssh, or with no Wayland session, a first
install runs in the terminal and says so. Once the shell is in, `./install.sh --gui` opens the window
for add-ons, the login screen and rebuilds.

| Flag | What it does |
|---|---|
| `--with keybinds` | These dotfiles, through `caelestia install` (what it replaces in `~/.config` is backed up to `~/.local/state/caelestia/backups` first) |
| `--with login-screen` | sddm and the [login theme](plugins/sddm/README.md), in your colours |
| `--with wormhole` | AstraSuite's Material 3 desktop portals, built into `~/.local` |
| `--with all`, `--without login-screen` | Every add-on, or drop one again (`--list-addons` for the list; `--with all` picks neither side of the portals pair) |
| `--features ocr,fonts` | Only these optional dependency groups (`--list-features` for the list, `''` for none) |
| `--app-picks browser:firefox,terminal:foot` | The app to answer each category's key, one a category: an app, or an installed alternate like `brave`, and `portals:gtk` / `portals:wormhole` for the desktop portals — a GTK pick puts the stock dialogs back where Wormhole answers |
| `--apps foot,firefox` | Ordinary apps to install along with the shell (`--list-apps` for the list, `all`, or `''` for none) |
| `--components spotify,discord` | Which optional parts of the dotfiles to add (`all`, or `''` for none) |
| `--install-deps false` | Skip the dependencies, if you already have them |
| `--repo-only` | Skip AUR packages, and on Fedora the source builds (caelestia-lib and the cli are still built) |
| `--modules 'plugin;shell'` | Build only these parts of the shell, `plugin` and `shell`, instead of all of it |
| `--shell-dir DIR` | Build the shell from a checkout elsewhere. In a clone of this repository the shell is `shell/`, right here, so this is only for an install from a copy of the dotfiles alone (the default then is `~/novae`) |
| `--gui`, `--terminal` | Always the window, or always the terminal |
| `-y` | Ask nothing and stay in the terminal: every choice as it starts out, and yes to every question |
| `--no-ping` | Skip the one anonymous install count the installer sends per machine |

Every question comes first, then the rest runs on its own: the password is asked for once, at the
start, and kept fresh, and pacman, the AUR helper and `caelestia install` take the answers already
given. One of the questions is whether to send the anonymous install count; `--no-ping` skips it.
Where the install is what puts in NetworkManager or bluez, it also switches their services on,
unless something else already runs the network.

Atlas goes on `Super + E`, the shell's own folder buttons and as the app that opens folders, each
only where you have not chosen something else.

**Fedora (45+)** uses the same commands. The installer enables the
[`errornointernet/quickshell`](https://copr.fedorainfracloud.org/coprs/errornointernet/quickshell/) COPR for
`quickshell-git` (Fedora's own `quickshell` is too old). It also enables the
[`sdegler/hyprland`](https://copr.fedorainfracloud.org/coprs/sdegler/hyprland/) COPR and installs Hyprland
with its portal packages. Fedora doesn't package m3shapes, libcava, `gpu-screen-recorder`, ftxui 7 or
the Material Symbols font, so those are built from source: the libraries and recorder into `/usr`, ftxui
into `/usr/local`, and the font into `/usr/local/share/fonts`. caelestia-lib and the cli are built into
`/usr` as they are on Arch, and the old Python cli's venv at `/opt/caelestia-cli` is removed if it is
there. `caelestia install` skips package installs off Arch and only puts the configs in place, so the
packages a component needs (spotify, discord and so on) are yours to install there.

### What gets installed

[`manifest.toml`](manifest.toml) lists every component, in groups: its packages (installed on Arch
only) and the files it puts in place. The installer asks which of the optional ones you want, and
`caelestia edit` changes the choice later; it is kept in `~/.config/caelestia/dots.json`.

| Group | On by default | Components |
|---|---|---|
| AUR helper | paru (yay when that is the one already installed) | The helper `caelestia install` builds its packages with |
| Desktop | all | The Hyprland config and session, the keyring, NetworkManager, Bluetooth, PipeWire with its volume control, the clipboard tools, the fonts and a set of command-line tools |
| Terminal | fish with starship and fastfetch; the terminal is the one picked on the installer's Apps page, and the CLI editor comes at its manifest default, changed on the cli's own configure page | The fish config, Foot's config, the prompt, fastfetch with `caelestia-fetch` beside it, and the CLI editor's config |
| Themes | all | The GTK and Qt themes and icon theme, the browser colours, and `theme-hooks`, below |
| Editors | none | VSCodium, its settings and an extension that follows your colours |
| Extras | none | Spotify with Spicetify, Discord (Equibop), Todoist, uwsm and Sung |

Upstream's themes aside, these follow the shell's colours, repainted after every scheme or wallpaper
change by `~/.config/caelestia/theme-hooks.sh` (added to `theme.postHook` in
`~/.config/caelestia/config.json`, after any hook you already have there):

| Component | What it themes |
|---|---|
| `fastfetch` | fastfetch, plus `caelestia-fetch`, an animated galaxy beside it |
| `browsers` | Firefox and Zen: a colour layer in every profile's `chrome/` folder |

## Updating

The shell updates itself from *Settings → Updates*, which pulls the whole checkout, rebuilds and
reinstalls the lib, the cli and the shell from it, and restarts the shell. Uncommitted changes are
stashed while it builds and put back afterwards.

For the dotfiles, use `caelestia update`, which pulls them and reapplies them. It does not upgrade
the system; pass `--system` to upgrade the system's packages in the same run. The installer itself
never upgrades the system either: it installs only what is missing.

To build by hand instead, run `./install-deps.sh` (the lib and the cli) and then `./install.sh`
(the shell), or see [shell/README.md](shell/README.md) for building the shell alone.

## Configuring

> [!CAUTION]
> You should never modify any files inside `~/.config/hypr/`, as this will cause conflicts during updates to the dots.
>
> Any personal changes should be made in `~/.config/caelestia/hypr-user.lua` or `hypr-vars.lua`, as
> the installation/update workflows never modify these files. Writing your own changes to files in `~/.config/hypr/`
> will prevent new updates from being applied, and you will have to reconcile conflicts every time you update manually.

### hypr-vars.lua

Most default Hyprland values can be modified by overriding variables in `~/.config/caelestia/hypr-vars.lua`. You can use this file to set
default apps, keybinds, mouse cursor, window decorations, and much more.
Use the [`variables.lua`](hypr/variables.lua) file as a reference for all available variables and their default values.

Example usage for `hypr-vars.lua`:

```lua
return {
  -- Changing default apps:
  browser          = "zen-browser",    -- Change default browser to Zen
  editor           = "code",           -- Change default editor to Code

  -- Changing window/decoration properties:
  blurEnabled      = false,            -- Disable window blur
  windowBorderSize = 3,                -- Increase window border size (default: 1)

  -- Changing keybinds:
  kbTerminal       = "SUPER + Return", -- Change the keybind for opening terminal
}
```

### hypr-user.lua

You can put any custom Hyprland configuration in `~/.config/caelestia/hypr-user.lua`. This file is loaded at the end of the Hyprland
loading sequence. This allows you to customise the behavior of Hyprland outside of the premade configs, including monitor layout, additional
keybinds, and window rules. It is preferable to use `hypr-vars.lua` for changes to options that the dots already manage
(e.g. keybinds, window borders, etc.). Still, for configuration that isn't covered by dots or needs to be managed outside variables,
any changes should be made in `hypr-user.lua`.
You can read more about configuring Hyprland on their [wiki](https://wiki.hypr.land/Configuring/Start/).

### Additional configuration

The shell's configuration is managed by `~/.config/caelestia/shell.json`, which modifies the shell's behavior.
The CLI config file (`~/.config/caelestia/config.json`) lets you adjust the CLI's theming, default apps, paths and
handling of special workspaces (`toggles`). The CLI used to read `~/.config/caelestia/cli.json`; the first
`caelestia update` after moving to the new CLI copies its settings into `config.json`, leaving any key
`config.json` already has as it is.
You can find more information on configuring the shell and the CLI in [shell/README.md](shell/README.md) and
[cli/README.md](cli/README.md).

## The login screen

The SDDM login screen is a theme in the shell's colours, with Wi-Fi, battery and a power menu, kept in
step with your scheme and wallpaper by the shell. The installer sets it up with
`./install.sh --with login-screen`; [plugins/sddm/README.md](plugins/sddm/README.md) has what it
writes, how to choose the screen it shows on, and how to install or update it by hand.

## Default keybinds

> [!TIP]
> All keybinds can be customised by overriding their corresponding variables in `hypr-vars.lua` (excluding the shell restart/kill binds).
> See [Configuring](#configuring) for more information.

### Launcher

| Keybind                   | Action        |
| ------------------------- | ------------- |
| `Super` (press & release) | Open launcher |

---

### Workspaces

| Keybind                                                                                | Action                                   |
| -------------------------------------------------------------------------------------- | ---------------------------------------- |
| `Super + 1~9, 0`                                                                       | Go to workspace 1~10                     |
| `Super + Alt + 1~9, 0`                                                                 | Move window to workspace 1~10            |
| `Ctrl + Super + 1~9, 0`                                                                | Go to workspace group (×10)              |
| `Super + Shift + 1~9, 0`                                                               | Move window to workspace 1~10 (silently) |
| `Ctrl + Super + Alt + 1~9, 0`                                                          | Move window to workspace group           |
| `Super + Alt + S`, `Ctrl + Super + Shift + Up`                                         | Move window to special workspace         |
| `Ctrl + Super + Shift + Down`                                                          | Move window out of special workspace     |
| `Super + Alt + Scroll Down`, `Super + Alt + Page_Down`, `Ctrl + Super + Shift + Right` | Move window to next workspace            |
| `Super + Alt + Scroll Up`, `Super + Alt + Page_Up`, `Ctrl + Super + Shift + Left`      | Move window to previous workspace        |
| `Super + Scroll Down`, `Ctrl + Super + Right`, `Super + Page_Down`                     | Go to next workspace                     |
| `Super + Scroll Up`, `Ctrl + Super + Left`, `Super + Page_Up`                          | Go to previous workspace                 |
| `Ctrl + Super + Scroll Down`                                                           | Go to next workspace group               |
| `Ctrl + Super + Scroll Up`                                                             | Go to previous workspace group           |

---

### Window groups

| Keybind                    | Action                         |
| -------------------------- | ------------------------------ |
| `Alt + Tab`                | Go to next window in group     |
| `Shift + Alt + Tab`        | Go to previous window in group |
| `Ctrl + Alt + Tab`         | Go to next group               |
| `Ctrl + Shift + Alt + Tab` | Go to previous group           |
| `Super + U`                | Move window out of group       |
| `Super + Comma`            | Toggle group                   |
| `Super + Shift + Comma`    | Lock active group              |

---

### Window actions

| Keybind                                       | Action                                       |
| --------------------------------------------- | -------------------------------------------- |
| `Super + Minus`, `Super + Alt + Left`         | Move window split left                       |
| `Super + Equal`, `Super + Alt + Right`        | Move window split right                      |
| `Super + Shift + Minus`, `Super + Alt + Up`   | Move window split up                         |
| `Super + Shift + Equal`, `Super + Alt + Down` | Move window split down                       |
| `Super + Left/Right/Up/Down`                  | Focus window in direction                    |
| `Super + Shift + Left/Right/Up/Down`          | Move window in direction                     |
| `Super + LMB`, `Super + Z + LMB`              | Move window (drag)                           |
| `Super + RMB`, `Super + X + LMB`              | Resize window (drag)                         |
| `Ctrl + Super + Backslash`                    | Center window                                |
| `Ctrl + Super + Alt + Backslash`              | Resize window to 55×70% of screen and center |
| `Super + Alt + Backslash`                     | Enable picture-in-picture mode for window    |
| `Super + P`                                   | Toggle pinned mode for window                |
| `Super + F`                                   | Toggle fullscreen mode for window            |
| `Super + Alt + F`                             | Toggle maximised mode for window             |
| `Super + Alt + Space`                         | Toggle floating mode for window              |
| `Super + Q`                                   | Close window                                 |

---

### Special workspace toggles

| Keybind                 | Action                          |
| ----------------------- | ------------------------------- |
| `Super + S`             | Toggle special workspace        |
| `Ctrl + Shift + Escape` | Toggle system monitor workspace |
| `Super + M`             | Toggle music workspace          |
| `Super + D`             | Toggle communication workspace  |
| `Super + R`             | Toggle todo workspace           |

The system monitor workspace runs `top` in the terminal.

---

### Applications

| Keybind          | Action                                |
| ---------------- | ------------------------------------- |
| `Super + T`      | Terminal (default: foot)              |
| `Super + W`      | Browser (default: firefox)            |
| `Super + C`      | Editor (default: codium)              |
| `Super + E`      | File explorer (Atlas)                 |
| `Ctrl + Alt + V` | Audio settings (default: pwvucontrol) |

---

### Utilities

| Keybind                   | Action              |
| ------------------------- | ------------------- |
| `Print`                   | Screenshot          |
| `Super + Shift + S`       | Screenshot (freeze) |
| `Super + Shift + Alt + S` | Screenshot (region) |
| `Ctrl + Alt + R`          | Record fullscreen   |
| `Super + Alt + R`         | Record with sound   |
| `Super + Shift + Alt + R` | Record region       |
| `Super + Shift + C`       | Colour picker       |

---

### Media

| Keybind                    | Action         |
| -------------------------- | -------------- |
| `Ctrl + Super + Space`     | Play/pause     |
| `Ctrl + Super + Equal`     | Next track     |
| `Ctrl + Super + Minus`     | Previous track |
| `Ctrl + Super + Backspace` | Stop playback  |
| `Super + Shift + M`        | Mute volume    |

---

### Miscellaneous

| Keybind               | Action                    |
| --------------------- | ------------------------- |
| `Ctrl + Alt + Delete` | Open shell session menu   |
| `Super + N`           | Toggle shell sidebar      |
| `Ctrl + Alt + C`      | Clear shell notifications |
| `Super + K`           | Show all shell panels     |
| `Super + L`           | Lock screen               |
| `Super + Alt + L`     | Restore shell lockscreen  |
| `Super + Shift + L`   | Run sleep command         |

---

### Clipboard / Emoji

| Keybind                  | Action                               |
| ------------------------ | ------------------------------------ |
| `Super + V`              | Open clipboard history               |
| `Super + Alt + V`        | Open clipboard history (delete mode) |
| `Ctrl + Shift + Alt + V` | Paste latest clipboard entry         |
| `Super + Period`         | Open emoji picker                    |

The clipboard history and the emoji picker are the shell's own popups.

---

### Shell panels and tools

| Keybind               | Action                                        |
| --------------------- | --------------------------------------------- |
| `Super + Tab`         | Toggle the window overview                    |
| `Super + A`           | Toggle the dashboard                          |
| `Super + Shift + U`   | Toggle utilities                              |
| `Super + I`           | Open settings (Nexus)                         |
| `Super + Shift + N`   | Toggle the notepad                            |
| `Super + Shift + T`   | Toggle the to-do list                         |
| `Super + Shift + D`   | Toggle do not disturb                         |
| `Super + Shift + F`   | Toggle floating mode for the workspace        |
| `Ctrl + Alt + Escape` | Click a window to force quit it               |
| `Super + Shift + O`   | Read the text out of part of the screen (OCR) |

The shell binds a few keys itself, whatever the config says: `Alt + Tab` and `Alt + Shift + Tab` for its
window switcher, `Super + Shift + Q` for the QR scanner plugin, and the trackpad gestures for the
overview and the notification popout. All the keys above can be changed on the Keybinds page in Nexus.

---

### Shell

| Keybind                    | Action        |
| -------------------------- | ------------- |
| `Ctrl + Super + Alt + R`   | Restart shell |
| `Ctrl + Super + Shift + R` | Kill shell    |

## Credits and licence

Renz-dots is GPL-3.0, like everything it descends from. The licence is in [LICENSE](LICENSE).

- **[caelestia-dots/caelestia](https://github.com/caelestia-dots/caelestia)** and
  **[caelestia-dots/shell](https://github.com/caelestia-dots/shell)** — the dotfiles, the cli, the
  library and the shell itself, by [@soramanew](https://github.com/soramanew) and the upstream
  contributors. Everything here is their work first.
- **[novae-dots](https://github.com/novae-dots)** — the fork these dotfiles, this shell and its
  add-ons were made in, by its maintainers and contributors; Renz-dots is that fork gathered into
  one repository.
- **[AstraSuite/Atlas](https://github.com/AstraSuite/Atlas)** and
  **[AstraSuite/Wormhole](https://github.com/AstraSuite/Wormhole)** — the file manager these dotfiles
  recommend and the Material 3 desktop portals the installer can build.

The shell's own credits, feature by feature, are in [shell/README.md](shell/README.md#credits).
