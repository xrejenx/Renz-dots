<h1 align=center>novae plugins</h1>

<div align=center>

Add-ons for [Renz-dots/shell](https://github.com/xrejenx/Renz-dots/tree/main/shell) that live outside the shell itself.

</div>

Browse and install them in *Nexus → Plugins*. Removing one keeps its settings.

| Plugin | What it does |
|---|---|
| [Let it snow](plugins/snow) | Snow that falls over the wallpaper and settles on the widgets |
| [Christmas lights](plugins/lights) | A string of lights around the screen and the settings window |
| [Drag select](plugins/dragselect) | A selection box to draw across the bare wallpaper |
| [GPU mode switching](plugins/supergfxctl) | Graphics modes through `supergfxctl`, from the launcher |
| [Shell priority fix](plugins/scheduling) | Stops ananicy treating the shell as a background daemon |
| [Desktop portals (Wormhole)](plugins/wormhole) | File, screen sharing and permission dialogs that match the shell |
| [AI search & chat](plugins/ai) | Ask an AI from the launcher, or chat with it in the sidebar |
| [Music player & library](plugins/music) | Plays your own music from a tab in the sidebar |
| [System-wide equalizer](plugins/equalizer) | Ten bands for everything you hear |
| [Phone integration](plugins/phone) | Send files to, browse and mirror an Android phone over KDE Connect |
| [Screen time](plugins/screentime) | Time in each app and on each website, and what it cost the battery |
| [Build watcher](plugins/builds) | A GitHub repository's builds in the notch, the taskbar and on the desktop |
| [QR & barcode scanner](plugins/qrscan) | Reads a code from a part of the screen |
| [Webcam mirror](plugins/webcam) | A live picture from the camera in a small window |
| [Login screen](plugins/loginscreen) | Installs the login screen below and keeps it up to date |

## Make your own

Copy [`template`](template) and follow [CONTRIBUTING.md](CONTRIBUTING.md). It runs from a folder on your
own machine, and a pull request puts it in the store.

## Login screen (`sddm/`)

An SDDM theme in the shell's colours, with Wi-Fi, battery and a power menu. The shell keeps it in
step with your scheme and wallpaper (its `sddm/sync-sddm.sh`, run by the login screen sync), so it
needs the shell installed to look right.

The [dotfiles](https://github.com/xrejenx/Renz-dots) installer at the root of the repository sets it
up with `./install.sh --with login-screen`, which also offers the choice between Wayland and X11 and
the screen the login screen is shown on. To install or update it by hand, from `plugins/`:

```sh
sudo ./sddm/install-theme.sh --current
```

Pass `--fingerprint` to allow fingerprint logins, or `--no-network` to leave out the Wi-Fi chip.
`--wayland` runs the login screen on Wayland and `--x11` on X11, and `--output NAME` keeps it to one
screen; [sddm/README.md](sddm/README.md) has what that writes and how to change it later.
`./sddm/preview.sh` opens the theme in a window without SDDM.

## Licence

The font in `assets/google-sans-flex` is under its own licence, included next to it.
