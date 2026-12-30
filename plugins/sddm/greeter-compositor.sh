#!/usr/bin/env bash
# greeter-compositor.sh — the wayland compositor that hosts the login screen.
#
# sddm starts this as the sddm user through [Wayland] CompositorCommand, which
# install-theme.sh points here, and starts the greeter inside it once its socket
# is up. it is labwc, reading its configuration from the sddm account's own
# directory (-C: only there, whatever XDG_CONFIG_* the greeter's environment
# carries), where install-theme.sh keeps autostart: the one screen the login
# screen is drawn on is picked there, with wlr-randr, as soon as labwc is up.
# without that file labwc enables every screen, as it does by default. the
# cursor is whatever sddm passes in XCURSOR_THEME and XCURSOR_SIZE.
#
# CAELESTIA_SDDM_LABWC_CONFIG names another configuration directory, to try this
# by hand. without labwc it falls back to weston, sddm's own default host.

set -eu

conf="${CAELESTIA_SDDM_LABWC_CONFIG:-}"
if [[ -z $conf ]]; then
    home=$(getent passwd sddm 2>/dev/null | cut -d: -f6 || true)
    conf="${home:-/var/lib/sddm}/.config/labwc"
fi

if command -v labwc >/dev/null 2>&1; then
    args=()
    if [[ -d $conf ]]; then
        args=(-C "$conf")
    fi
    # exec, so sddm's stop reaches labwc itself
    exec labwc "${args[@]}"
fi

echo "greeter-compositor: labwc is not installed, so the login screen is hosted by weston instead" >&2
exec weston --shell=kiosk
