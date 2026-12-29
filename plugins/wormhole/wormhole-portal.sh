#!/usr/bin/env bash
#
# wormhole-portal.sh — build and set up AstraSuite/Wormhole, the Material 3
# xdg-desktop-portal backend whose dialogs follow the shell's colours and shapes.
#
# Everything goes under ~/.local and ~/.config, so no root is needed.
#
#   wormhole-portal.sh --status   print the state as key=value lines
#   wormhole-portal.sh --install  fetch, build and install Wormhole, then select it
#   wormhole-portal.sh --remove   remove the files installed here and restore the portal config
#   wormhole-portal.sh --enable   select Wormhole for desktop portals
#   wormhole-portal.sh --disable  put the previous portal config back
#   wormhole-portal.sh --restart  restart xdg-desktop-portal so the change takes effect

set -euo pipefail

REPO_URL="${WORMHOLE_REPO_URL:-https://github.com/AstraSuite/Wormhole.git}"
PREFIX="${HOME}/.local"
BIN_DIR="${PREFIX}/bin"
DATA_DIR="${PREFIX}/share"
CONFIG_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/xdg-desktop-portal"
CONFIG_FILE="${CONFIG_DIR}/portals.conf"
BACKUP_FILE="${CONFIG_DIR}/portals.conf.bak-wormhole"
SOURCE_DIR="${XDG_CACHE_HOME:-${HOME}/.cache}/novae/wormhole"
# a checkout made before the project was renamed from cykler-caelestia is still used
OLD_SOURCE_DIR="${XDG_CACHE_HOME:-${HOME}/.cache}/cykler-caelestia/wormhole"
if [[ ! -e $SOURCE_DIR && -d $OLD_SOURCE_DIR/.git ]]; then
    SOURCE_DIR="$OLD_SOURCE_DIR"
fi
BUILD_DIR="${SOURCE_DIR}/build"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# wallpaper: upstream returns (u, a{sv}) from the Wallpaper portal methods, but xdg-desktop-portal
# expects only (u), so accepting the wallpaper dialog failed.
# date column: the file picker's list view drew long dates over the file sizes.
# sort menu: the file picker could sort its files but had no control for it.
# font memory: every icon style loaded its own copy of the icon font, some 400 MB in all.
# close window: closing a dialog's window ended the daemon, and Escape did nothing in the file picker.
# recent files: Recent was opened as a folder of that name, so it was always empty.
# smooth scrolling: the shell's own wheel and trackpad scrolling, in place of Qt's short, uneven steps.
# They are applied in this order, and later ones build on earlier ones.
PATCHES=(
    "${SCRIPT_DIR}/wormhole-wallpaper-fix.patch"
    "${SCRIPT_DIR}/wormhole-date-column-fix.patch"
    "${SCRIPT_DIR}/wormhole-sort-menu.patch"
    "${SCRIPT_DIR}/wormhole-font-memory.patch"
    "${SCRIPT_DIR}/wormhole-close-window.patch"
    "${SCRIPT_DIR}/wormhole-recent-files.patch"
    "${SCRIPT_DIR}/wormhole-smooth-scrolling.patch"
)
WORMHOLE_BIN="${BIN_DIR}/wormhole"
MARKER="# Written by novae for AstraSuite/Wormhole"
OLD_MARKER="# Written by cykler-caelestia for AstraSuite/Wormhole"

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

wormhole_binary() {
    if [[ -x $WORMHOLE_BIN ]]; then
        printf '%s' "$WORMHOLE_BIN"
    elif have wormhole; then
        command -v wormhole
    fi
}

wormhole_installed() {
    [[ -n $(wormhole_binary) ]] || return 1
    [[ -f "${DATA_DIR}/xdg-desktop-portal/portals/wormhole.portal" || -f /usr/share/xdg-desktop-portal/portals/wormhole.portal || -f /usr/local/share/xdg-desktop-portal/portals/wormhole.portal ]]
}

# Applies the fixes the source does not have yet. Returns 0 if any was just applied and 1 if there
# was nothing to do. One that no longer matches the source is reported and skipped.
apply_fixes() {
    local patch applied=1
    [[ -d $SOURCE_DIR/.git ]] || return 1
    for patch in "${PATCHES[@]}"; do
        [[ -f $patch ]] || continue
        if git -C "$SOURCE_DIR" apply --reverse --check "$patch" >/dev/null 2>&1; then
            continue
        fi
        if git -C "$SOURCE_DIR" apply --check "$patch" >/dev/null 2>&1; then
            git -C "$SOURCE_DIR" apply "$patch"
            applied=0
        else
            say "Could not apply $(basename "$patch"); the source may have changed upstream."
        fi
    done
    return "$applied"
}

portal_conf_is_wormhole() {
    [[ -f $CONFIG_FILE ]] && grep -Eq '^[[:space:]]*[^#;]*wormhole' "$CONFIG_FILE"
}

restart_portals() {
    # Make the session bus read the new service files and start the patched portal service.
    # The session bus is often older than ~/.local/share/dbus-1/services (for example when the
    # shell was already running when the plugin was installed), so without ReloadConfig the
    # portal backend is not activatable until the next login.
    if ! have systemctl; then
        if have busctl; then
            busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null 2>&1 || true
        fi
        return 0
    fi
    systemctl --user daemon-reload 2>/dev/null || true
    if have busctl; then
        busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null 2>&1 || true
    fi
    systemctl --user restart xdg-desktop-portal.service 2>/dev/null || true
}

enable_portal() {
    mkdir -p "$CONFIG_DIR"
    if [[ -f $CONFIG_FILE ]] && ! portal_conf_is_wormhole && [[ ! -e $BACKUP_FILE ]]; then
        cp "$CONFIG_FILE" "$BACKUP_FILE"
    fi
    {
        printf '%s\n' "$MARKER"
        printf '[preferred]\n'
        printf 'default=hyprland;gtk\n'
        # NOTE(fork): send the dialogs Wormhole implements to Wormhole, keep the rest on the
        # existing backends. Screenshot stays on Hyprland/GTK: the shell uses its own screenshot
        # region picker and colour picker, and Wormhole's versions do not work as wanted.
        printf 'org.freedesktop.impl.portal.Access=wormhole;gtk\n'
        printf 'org.freedesktop.impl.portal.Account=wormhole;gtk\n'
        printf 'org.freedesktop.impl.portal.AppChooser=wormhole;gtk\n'
        printf 'org.freedesktop.impl.portal.Camera=wormhole;hyprland;gtk\n'
        printf 'org.freedesktop.impl.portal.DynamicLauncher=wormhole;gtk\n'
        printf 'org.freedesktop.impl.portal.FileChooser=wormhole;gtk\n'
        printf 'org.freedesktop.impl.portal.ScreenCast=wormhole;hyprland;gtk\n'
        printf 'org.freedesktop.impl.portal.Wallpaper=wormhole;gtk\n'
        printf 'org.freedesktop.impl.portal.Screenshot=hyprland;gtk\n'
    } >"$CONFIG_FILE"
}

disable_portal() {
    if have systemctl; then
        systemctl --user stop xdg-desktop-portal-wormhole.service 2>/dev/null || true
    fi
    [[ -f $CONFIG_FILE ]] || return 0
    grep -qF -e "$MARKER" -e "$OLD_MARKER" "$CONFIG_FILE" || return 0
    if [[ -f $BACKUP_FILE ]]; then
        mv "$BACKUP_FILE" "$CONFIG_FILE"
    else
        rm -f "$CONFIG_FILE"
    fi
}

status() {
    local installed=0 configured=0 source=0 service="inactive"
    wormhole_installed && installed=1
    portal_conf_is_wormhole && configured=1
    [[ -d $SOURCE_DIR/.git ]] && source=1
    service=$(systemctl --user is-active xdg-desktop-portal.service 2>/dev/null || true)
    [[ -n $service ]] || service="inactive"
    printf 'installed=%s\n' "$installed"
    printf 'configured=%s\n' "$configured"
    printf 'portalService=%s\n' "$service"
    printf 'source=%s\n' "$source"
    printf 'binary=%s\n' "$(wormhole_binary || true)"
}

install_wormhole() {
    local jobs=2
    if have nproc; then
        jobs=$(nproc)
    fi

    if wormhole_installed; then
        if [[ -d $SOURCE_DIR/.git && -d $BUILD_DIR ]]; then
            if apply_fixes; then
                say "Rebuilding Wormhole with the latest fixes"
                cmake --build "$BUILD_DIR" --parallel "$jobs"
                cmake --install "$BUILD_DIR"
                # it runs as its own service, so the old build would stay loaded until the next login
                if have systemctl; then
                    systemctl --user try-restart xdg-desktop-portal-wormhole.service 2>/dev/null || true
                fi
            else
                say "Wormhole is already installed in ${PREFIX}"
            fi
        else
            say "Wormhole is already installed in ${PREFIX}"
        fi
    else
        have git || fail "git is needed to fetch Wormhole"
        have cmake || fail "cmake is needed to build Wormhole"
        if ! have c++ && ! have g++ && ! have clang++; then
            fail "a C++ compiler (c++, g++ or clang++) is needed to build Wormhole"
        fi

        if [[ -d $SOURCE_DIR/.git ]]; then
            say "Updating the Wormhole source"
            git -C "$SOURCE_DIR" pull --ff-only --quiet || say "Could not update the source; using the copy already there."
        elif [[ -e $SOURCE_DIR ]]; then
            fail "${SOURCE_DIR} exists but is not a git checkout; remove it and try again"
        else
            say "Fetching Wormhole from ${REPO_URL}"
            mkdir -p "$(dirname "$SOURCE_DIR")"
            git clone --depth 1 --quiet "$REPO_URL" "$SOURCE_DIR"
        fi

        apply_fixes || true

        say "Configuring Wormhole"
        # CMAKE_INSTALL_LIBDIR=share puts the systemd user unit in ~/.local/share/systemd/user,
        # where the user manager looks for units, rather than ~/.local/lib/systemd/user
        cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX="$PREFIX" \
            -DCMAKE_INSTALL_LIBDIR=share \
            -DWORMHOLE_VERSION="${WORMHOLE_VERSION:-1.0.0}"

        say "Building Wormhole (this can take a few minutes)"
        cmake --build "$BUILD_DIR" --parallel "$jobs"

        say "Installing Wormhole into ${PREFIX}"
        cmake --install "$BUILD_DIR"
    fi

    enable_portal
    restart_portals
    say "Wormhole is installed and selected for desktop portals. Log out and back in if an app keeps the old dialog."
}

remove_wormhole() {
    disable_portal
    if have systemctl; then
        systemctl --user stop xdg-desktop-portal-wormhole.service 2>/dev/null || true
    fi
    rm -f "${BIN_DIR}/wormhole" \
        "${BIN_DIR}/xdg-desktop-portal-wormhole" \
        "${DATA_DIR}/xdg-desktop-portal/portals/wormhole.portal" \
        "${DATA_DIR}/dbus-1/services/org.freedesktop.impl.portal.Desktop.wormhole.service" \
        "${DATA_DIR}/systemd/user/xdg-desktop-portal-wormhole.service" \
        "${DATA_DIR}/xdg-desktop-portal/wormhole-portals.conf"
    restart_portals
    say "Wormhole was removed and the previous portal settings were put back."
}

case "${1:---status}" in
    --status)
        status
        ;;
    --install)
        install_wormhole
        ;;
    --remove)
        remove_wormhole
        ;;
    --enable)
        wormhole_installed || fail "Wormhole is not installed yet"
        enable_portal
        restart_portals
        say "Desktop portals now use Wormhole."
        ;;
    --disable)
        disable_portal
        restart_portals
        say "Desktop portals no longer use Wormhole."
        ;;
    --restart)
        restart_portals
        say "Restarted xdg-desktop-portal."
        ;;
    *)
        fail "Unknown option: $1 (use --status, --install, --remove, --enable, --disable or --restart)"
        ;;
esac
