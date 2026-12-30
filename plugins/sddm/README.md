# The login screen on Wayland, and which screen it shows on

The installer (`./install.sh --with login-screen`) calls `plugins/sddm/install-theme.sh`
as root. With `--wayland` chosen it installs `labwc` and `wlr-randr` first, then runs

```
sudo plugins/sddm/install-theme.sh --current --wayland --output HDMI-A-1
```

What that writes:

| File | What it holds |
| --- | --- |
| `/etc/sddm.conf.d/zz-novae.conf` | the theme (`Current=novae`) |
| `/etc/sddm.conf.d/zz-novae-wayland.conf` | `DisplayServer=wayland`, and `CompositorCommand=` pointing at `greeter-compositor.sh` in the theme. Named to sort last, because the last `conf.d` file to set a key wins |
| `/etc/sddm.conf.d/caelestia-greeter.conf` | the greeter's environment, including `QT_WAYLAND_SHELL_INTEGRATION=layer-shell` while Wayland is on |
| `/usr/share/sddm/themes/novae/greeter-output.conf` | the chosen screen, where the settings page reads it without root |
| `/var/lib/sddm/.config/labwc/autostart` | one `wlr-randr` call, run by labwc as soon as it is up |

The greeter still uses the novae theme. SDDM starts `greeter-compositor.sh`, which runs
labwc reading only that configuration directory, and starts the greeter inside it once the
Wayland socket appears.

## Changing the screen, or going back to X11

Later runs keep whatever was set before, so only the flag you want to change is needed:

```
# another screen
sudo plugins/sddm/install-theme.sh --output DP-1

# every screen again
sudo plugins/sddm/install-theme.sh --output ""

# back to sddm's own X11 greeter
sudo plugins/sddm/install-theme.sh --x11

# and on again, keeping the screen chosen before
sudo plugins/sddm/install-theme.sh --wayland
```

`sddm-outputs.sh` (in this directory, and installed beside the theme) prints the connected
screens, one per line; `sddm-outputs.sh --current` prints the one the greeter is set to.
Neither needs root. The login screen's settings page in the shell has the same switch and
a picker, and asks for your password through polkit.

## What happens at boot

- The chosen screen is placed at `0,0` and every other connected screen is switched off,
  in a single `wlr-randr` request, so nothing is shown in between. The session you log into
  is a separate compositor: every screen is on again there.
- If the chosen screen is not connected when the greeter starts (a cable pulled, a dock
  unplugged), nothing is touched and the login screen shows on every screen, as the X11
  greeter does. A removed cable never leaves a blank login screen.
- If labwc is not installed when `--wayland` is given, the script stops with a message
  rather than leaving a login screen that cannot start. Without `wlr-randr` the greeter
  still runs, on every screen.
- A `CompositorCommand` or `GreeterEnvironment` set by another program in `sddm.conf` or
  another `conf.d` file is left alone; the script says so. Add
  `QT_WAYLAND_SHELL_INTEGRATION=layer-shell` to that `GreeterEnvironment` yourself, or the
  greeter opens as an ordinary window.

The screen choice applies to the Wayland greeter only. Under X11 the greeter shows on every
screen, as it always has; the choice is kept for when Wayland is switched on again.

## Trying it without installing anything

`preview.sh` still opens the theme in a window. To check what the installer would write,
point its overrides at a scratch directory: `CAELESTIA_SDDM_CONF_D`, `CAELESTIA_PAM_SDDM`,
`CAELESTIA_SYSTEMD_DIR`, `CAELESTIA_SDDM_HOME` (the sddm account's home) and a destination
argument.
