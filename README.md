<h1 align=center>cykler-caelestia plugins</h1>

<div align=center>

Add-ons for [cykler-caelestia/shell](https://github.com/cykler-caelestia/shell) that live outside the shell itself.

</div>

## Login screen (`sddm/`)

An SDDM theme in the shell's colours, with Wi-Fi, battery and a power menu. The shell keeps it in
step with your scheme and wallpaper (its `sddm/sync-sddm.sh`, run by the login screen sync), so it
needs the shell installed to look right.

The [dotfiles](https://github.com/cykler-caelestia/dotfiles) installer sets it up with
`./install.sh --with login-screen`. To install or update it by hand:

```sh
sudo ./sddm/install-theme.sh --current
```

Pass `--fingerprint` to allow fingerprint logins, or `--no-network` to leave out the Wi-Fi chip.
`./sddm/preview.sh` opens the theme in a window without SDDM.

## Licence

The font in `assets/google-sans-flex` is under its own licence, included next to it.
