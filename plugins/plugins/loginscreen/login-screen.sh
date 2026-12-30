#!/usr/bin/env bash
#
# login-screen.sh — installs and removes novae's SDDM login screen, which lives in
# Renz-dots/plugins. Driven by LoginScreen.qml.
#
# The theme is fetched into the same checkout the dotfiles installer uses, as this account. The
# part that needs root (sddm itself, the theme under /usr/share and its /etc files) runs through
# one pkexec, so the password is asked for once per action.
#
#   login-screen.sh --status                   print the state as key=value lines
#   login-screen.sh --install                  fetch the theme, install sddm if needed, select the theme
#   login-screen.sh --remove                   take the theme and its /etc files out again
#   login-screen.sh --fingerprint on|off       allow a fingerprint at the login screen, or stop
#   login-screen.sh --network on|off           show the Wi-Fi name and signal on it, or stop
#   login-screen.sh --wayland on|off           draw it on wayland (in labwc), or on x11 again
#   login-screen.sh --output NAME|""           the one screen it is drawn on, or every screen
#   login-screen.sh --preview                  open it in a window, without sddm
#
# --root-install and --root-remove are this script's own root half, run through pkexec.

set -euo pipefail

REPO_URL="${CAELESTIA_PLUGINS_URL:-https://github.com/xrejenx/Renz-dots.git}"
DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
PLUGINS_DIR="$DATA_HOME/novae/plugins"
# a checkout made before the project was renamed from cykler-caelestia is still used
if [[ ! -d $PLUGINS_DIR/.git && -d $DATA_HOME/cykler-caelestia/plugins/.git ]]; then
    PLUGINS_DIR="$DATA_HOME/cykler-caelestia/plugins"
fi
THEME_DIR=/usr/share/sddm/themes/novae
OLD_THEME_DIR=/usr/share/sddm/themes/cykler-caelestia
CONF_D=/etc/sddm.conf.d
THEME_CONF="$CONF_D/zz-novae.conf"
OLD_THEME_CONF="$CONF_D/zz-cykler-caelestia.conf"
GREETER_CONF="$CONF_D/caelestia-greeter.conf"
WAYLAND_CONF="$CONF_D/zz-novae-wayland.conf"
PAM_SDDM=/etc/pam.d/sddm
NET_UNIT=/etc/systemd/system/caelestia-sddm-net.service
NET_TIMER=/etc/systemd/system/caelestia-sddm-net.timer
SELF="$(realpath "${BASH_SOURCE[0]}")"
# the shell's own script, handed over by LoginScreen.qml
SYNC="${CAELESTIA_SDDM_SYNC:-/etc/xdg/quickshell/caelestia/sddm/sync-sddm.sh}"
# extended regexes: either name the block has been written under
FP_BEGIN="# >>> (novae|cykler-caelestia): fingerprint login"
FP_END="# <<< (novae|cykler-caelestia): fingerprint login"

say() {
    printf '==> %s\n' "$*"
}

fail() {
    printf 'ERROR: %s\n' "$*"
    exit 1
}

have() {
    command -v "$1" >/dev/null 2>&1
}

theme_installed() {
    [[ -f $THEME_DIR/Main.qml || -f $OLD_THEME_DIR/Main.qml ]]
}

theme_current() {
    grep -Eqs '^[[:space:]]*Current=(novae|cykler-caelestia)[[:space:]]*$' "$THEME_CONF" "$OLD_THEME_CONF"
}

fingerprint_on() {
    grep -Eqs "^$FP_BEGIN" "$PAM_SDDM"
}

fingerprint_available() {
    local d
    for d in /usr/lib/security /usr/lib64/security /lib/security /lib/x86_64-linux-gnu/security; do
        [[ -e $d/pam_fprintd.so ]] && return 0
    done
    return 1
}

network_on() {
    [[ -e $NET_TIMER ]]
}

# sddm reads /etc/sddm.conf first and then conf.d in name order; the last file
# to say which display server draws the greeter wins
display_server() {
    local f line
    for f in /etc/sddm.conf "$CONF_D"/*.conf; do
        [[ -f $f ]] || continue
        line=$(sed -n '/^\[General\]/,/^\[/s/^[[:space:]]*DisplayServer=//p' "$f" | tail -1 | tr -d '[:space:]')
        [[ -n $line ]] && printf '%s' "$line"
    done
    return 0
}

# the screen install-theme.sh was last given, kept in the installed theme
greeter_output() {
    [[ -x $THEME_DIR/sddm-outputs.sh ]] || return 0
    "$THEME_DIR/sddm-outputs.sh" --current
}

# The display manager that owns the seat, if it is not sddm: only one can, and sddm is left
# switched off rather than fighting it
other_dm() {
    have systemctl || return 0
    systemctl list-unit-files --type=service --no-legend 2>/dev/null |
        awk '$1 ~ /^(gdm|lightdm|ly|greetd|lxdm|xdm|plasmalogin)\.service$/ && $2 == "enabled" { sub(/\.service$/, "", $1); print $1; exit }'
}

status() {
    printf 'installed=%s\n' "$(theme_installed && echo 1 || echo 0)"
    printf 'current=%s\n' "$(theme_current && echo 1 || echo 0)"
    printf 'sddm=%s\n' "$(have sddm && echo 1 || echo 0)"
    printf 'sddmEnabled=%s\n' "$(have systemctl && [[ $(systemctl is-enabled sddm.service 2>/dev/null) == enabled ]] && echo 1 || echo 0)"
    printf 'otherDm=%s\n' "$(other_dm)"
    printf 'fingerprint=%s\n' "$(fingerprint_on && echo 1 || echo 0)"
    printf 'fingerprintAvailable=%s\n' "$(fingerprint_available && echo 1 || echo 0)"
    printf 'network=%s\n' "$(network_on && echo 1 || echo 0)"
    printf 'wayland=%s\n' "$([[ $(display_server) == wayland ]] && echo 1 || echo 0)"
    printf 'output=%s\n' "$(greeter_output)"
    outputs=""
    [[ -x $THEME_DIR/sddm-outputs.sh ]] && outputs=$("$THEME_DIR/sddm-outputs.sh" 2>/dev/null | tr '\n' ' ' | sed 's/ $//')
    printf 'outputs=%s\n' "$outputs"
    printf 'checkout=%s\n' "$([[ -d $PLUGINS_DIR/.git ]] && echo 1 || echo 0)"
}

# The theme's checkout, as this account: cloned the first time, brought up to date after that
fetch() {
    have git || fail "git is needed to fetch the login screen"
    if [[ -d $PLUGINS_DIR/.git ]]; then
        say "Updating the theme from Renz-dots/plugins"
        git -C "$PLUGINS_DIR" pull --ff-only --quiet ||
            say "Could not update $PLUGINS_DIR; using the copy already there"
    else
        say "Fetching the theme from Renz-dots/plugins"
        mkdir -p "$(dirname "$PLUGINS_DIR")"
        git clone --depth 1 --quiet "$REPO_URL" "$PLUGINS_DIR" || fail "Could not fetch $REPO_URL"
    fi
    [[ -x $(theme_plugins)/sddm/install-theme.sh ]] || fail "$(theme_plugins) has no sddm/install-theme.sh"
}

# Where the theme's files are: a checkout of the plugins' own has sddm/ at its root,
# and a clone of the one repository has the plugins a level down, under plugins/.
# Resolved every time it is asked, so it is right whatever the checkout is
theme_plugins() {
    if [[ ! -x $PLUGINS_DIR/sddm/install-theme.sh && -x $PLUGINS_DIR/plugins/sddm/install-theme.sh ]]; then
        printf '%s' "$PLUGINS_DIR/plugins"
    else
        printf '%s' "$PLUGINS_DIR"
    fi
}

# install-theme.sh puts back whatever its flags say, so every run passes the full state:
# the fingerprint as it is unless asked to change, and the Wi-Fi chip likewise
theme_flags() {
    local fingerprint=$1 network=$2
    case $fingerprint in
        on) printf '%s\n' --fingerprint ;;
        off) printf '%s\n' --no-fingerprint ;;
    esac
    [[ $network == off ]] && printf '%s\n' --no-network
    return 0
}

# Runs the root half through pkexec, which asks for the password
as_root() {
    have pkexec || fail "pkexec is needed to install the login screen (polkit)"
    local code=0
    pkexec "$(command -v bash)" "$SELF" "$@" || code=$?
    case $code in
        0) ;;
        126 | 127) fail "Cancelled: the password was not given" ;;
        *) fail "The change did not finish (exit $code)" ;;
    esac
}

# Paints it in this account's colours and wallpaper now, rather than at the next change
paint() {
    if [[ -f $SYNC ]]; then
        bash "$SYNC" >/dev/null 2>&1 || say "Could not paint it in your colours yet; it follows the next wallpaper change"
    fi
}

apply() {
    local fingerprint=$1 network=$2
    shift 2
    theme_installed || fail "The login screen is not installed yet"
    [[ -d $PLUGINS_DIR/.git ]] || fetch
    mapfile -t flags < <(theme_flags "$fingerprint" "$network")
    theme_current && flags+=(--current)
    as_root --root-install "$(theme_plugins)" "${flags[@]}" "$@"
    paint
}

root_install() {
    [[ $EUID -eq 0 ]] || fail "--root-install runs as root, through pkexec"
    local dir=$1
    shift
    [[ -x $dir/sddm/install-theme.sh ]] || fail "$dir has no sddm/install-theme.sh"

    if ! have sddm; then
        say "Installing sddm, which draws the login screen"
        if have pacman; then
            pacman -S --needed --noconfirm sddm
        elif have dnf; then
            dnf install -y sddm
        else
            fail "Install sddm with your package manager, then try again"
        fi
    fi

    local other
    other=$(other_dm)
    # the wayland greeter is hosted by labwc, and its screen is chosen with wlr-randr
    if [[ " $* " == *" --wayland "* ]]; then
        for pkg in labwc wlr-randr; do
            have "$pkg" && continue
            say "Installing $pkg, which draws the wayland login screen"
            if have pacman; then
                pacman -S --needed --noconfirm "$pkg"
            elif have dnf; then
                dnf install -y "$pkg"
            else
                fail "Install $pkg with your package manager, then try again"
            fi
        done
    fi
    if [[ -n $other ]]; then
        say "$other is the display manager, so sddm is left switched off"
    elif [[ $(systemctl is-enabled sddm.service 2>/dev/null) != enabled ]]; then
        # enabled, not started: starting it here would end the session this runs in
        say "Switching sddm on for the next boot"
        systemctl enable sddm.service
    fi

    "$dir/sddm/install-theme.sh" "$@"
}

root_remove() {
    [[ $EUID -eq 0 ]] || fail "--root-remove runs as root, through pkexec"

    if [[ -f $PAM_SDDM ]] && grep -Eqs "^$FP_BEGIN" "$PAM_SDDM"; then
        sed -Ei "/^$FP_BEGIN/,/^$FP_END/d" "$PAM_SDDM"
        say "Took the fingerprint login out of $PAM_SDDM"
    fi

    if [[ -e $NET_TIMER || -e $NET_UNIT ]]; then
        have systemctl && systemctl disable --now caelestia-sddm-net.timer >/dev/null 2>&1 || true
        rm -f "$NET_TIMER" "$NET_UNIT"
        have systemctl && systemctl daemon-reload || true
    fi

    rm -f "$THEME_CONF" "$OLD_THEME_CONF" "$WAYLAND_CONF"
    # the labwc startup file install-theme.sh wrote for the greeter, and nothing else there
    local sddm_home autostart
    sddm_home=$(getent passwd sddm 2>/dev/null | cut -d: -f6 || true)
    autostart="${sddm_home:-/var/lib/sddm}/.config/labwc/autostart"
    if grep -qsF "written by (novae|cykler-caelestia)'s install-theme.sh" "$autostart"; then
        rm -f "$autostart"
    fi
    # only the copy install-theme.sh wrote; a GreeterEnvironment someone set by hand stays
    if grep -Eqs "written by (novae|cykler-caelestia)'s install-theme.sh" "$GREETER_CONF"; then
        rm -f "$GREETER_CONF"
    fi
    rm -rf "$THEME_DIR" "$OLD_THEME_DIR"
    say "Removed the login screen. sddm itself is still installed and shows its own theme."
}

case "${1:-}" in
    --status)
        status
        ;;
    --install)
        fetch
        # a fingerprint is left as pam has it; the Wi-Fi chip is on unless it was switched off
        mapfile -t flags < <(theme_flags "" "$(theme_installed && ! network_on && echo off || echo on)")
        as_root --root-install "$(theme_plugins)" --current "${flags[@]}"
        paint
        say "Installed. It shows the next time sddm starts, at the next boot."
        ;;
    --remove)
        as_root --root-remove
        ;;
    --fingerprint)
        [[ ${2:-} == on || ${2:-} == off ]] || fail "--fingerprint takes on or off"
        if [[ $2 == on ]] && ! fingerprint_available; then
            fail "pam_fprintd.so is not installed; install fprintd and enrol a finger first"
        fi
        apply "$2" "$(network_on && echo on || echo off)"
        say "Fingerprint login is $2."
        ;;
    --network)
        [[ ${2:-} == on || ${2:-} == off ]] || fail "--network takes on or off"
        apply "" "$2"
        say "The Wi-Fi chip is $2."
        ;;
    --wayland)
        [[ ${2:-} == on || ${2:-} == off ]] || fail "--wayland takes on or off"
        if [[ $2 == on ]]; then
            apply "" "$(network_on && echo on || echo off)" --wayland
        else
            apply "" "$(network_on && echo on || echo off)" --x11
        fi
        say "The login screen is drawn on $2."
        ;;
    --output)
        apply "" "$(network_on && echo on || echo off)" --output "${2-}"
        if [[ -n ${2:-} ]]; then
            say "The login screen is drawn on $2."
        else
            say "The login screen is drawn on every screen."
        fi
        ;;
    --preview)
        [[ -d $PLUGINS_DIR/.git ]] || fetch
        exec "$(theme_plugins)/sddm/preview.sh"
        ;;
    --root-install)
        shift
        root_install "$@"
        ;;
    --root-remove)
        root_remove
        ;;
    *)
        fail "Unknown option: ${1:-} (use --status, --install, --remove, --fingerprint, --network or --preview)"
        ;;
esac
