#!/usr/bin/env bash
#
# autostartup.sh — make the shell start when Hyprland starts, so a reboot brings
# the desktop up on its own and `caelestia shell start` is not needed by hand.
#
# Usage:
#   ./autostartup.sh            # add the start to your Hyprland config, unless it is there already
#   ./autostartup.sh --remove   # take out the block this script added
#   ./autostartup.sh --status   # say whether the shell starts at login, and change nothing
#
# Both config shapes this ecosystem has are handled: a Hyprland config in lua
# (hyprland.lua, the one these dotfiles deploy, which Hyprland evaluates) gets the
# hl.on handler, and a plain hyprland.conf gets exec-once. Whatever is added is
# wrapped in marker comments, so --remove takes exactly that back out and nothing
# of yours. Running it again never adds a second one.
#
# The installer runs this itself after a successful install.

set -euo pipefail

MARK="novae shell autostart"
CONF_ROOT="${XDG_CONFIG_HOME:-$HOME/.config}"
CONF_DIR="$CONF_ROOT/hypr"
LUA_CONF="$CONF_DIR/hyprland.lua"
PLAIN_CONF="$CONF_DIR/hyprland.conf"
# the same three places install.sh's shell_autostarts looks, so what this script
# sets and what the installer detects are always the same thing
AUTOSTART_HINT='caelestia shell|qs (-c|--config) caelestia|quickshell (-c|--config) caelestia'

mode="${1:-apply}"

say() { printf '%s\n' "$*"; }
fail() { printf 'autostartup: %s\n' "$*" >&2; exit 1; }
usage() {
    say "Usage: ./autostartup.sh [--remove | --status]"
    say "  (no argument)  the shell starts when Hyprland starts"
    say "  --remove       take the marked autostart block back out"
    say "  --status       say whether the shell starts at login, and change nothing"
}

starts_at_login() {
    grep -RqsE "$AUTOSTART_HINT" "$CONF_DIR" "$CONF_ROOT/caelestia/hypr-user.lua" "$CONF_ROOT/autostart"
}

# -- config_file; the file the start goes in: the lua config when there is one
# (the shape these dotfiles deploy), else the plain one
config_file() {
    if [[ -f $LUA_CONF ]]; then
        printf '%s' "$LUA_CONF"
    elif [[ -f $PLAIN_CONF ]]; then
        printf '%s' "$PLAIN_CONF"
    else
        return 1
    fi
}

apply() {
    if ! command -v caelestia >/dev/null 2>&1; then
        fail "caelestia is not installed, so there is nothing to start — run ./install.sh first"
    fi

    if starts_at_login; then
        say "The shell already starts with Hyprland."
        return 0
    fi

    local conf
    conf=$(config_file) || fail "no Hyprland config found in $CONF_DIR — create one, or rerun the installer with --with keybinds for these dotfiles"

    if [[ $conf == "$LUA_CONF" ]]; then
        {
            printf '\n-- >>> %s >>>\n' "$MARK"
            printf '%s\n' 'hl.on("hyprland.start", function() hl.exec_cmd("caelestia shell start -d") end)'
            printf -- '-- <<< %s <<<\n' "$MARK"
        } >> "$conf"
    else
        {
            printf '\n# >>> %s >>>\n' "$MARK"
            printf 'exec-once = caelestia shell start -d\n'
            printf '# <<< %s <<<\n' "$MARK"
        } >> "$conf"
    fi
    say "The shell now starts with Hyprland (added to $conf)."
}

remove_block() {
    local conf removed=0
    for conf in "$LUA_CONF" "$PLAIN_CONF"; do
        [[ -f $conf ]] || continue
        if grep -qs "$MARK" "$conf"; then
            # the markers and everything between them: exactly what apply added
            sed -i "/$MARK >>>/,/$MARK <<</d" "$conf"
            removed=1
            say "The shell no longer starts with Hyprland (removed from $conf)."
        fi
    done
    (( $removed )) || say "Nothing to remove: the shell was not set to start at login."
}

status() {
    if starts_at_login; then
        say "The shell starts with Hyprland."
        return 0
    fi
    say "Nothing starts the shell at login yet."
    return 1
}

case "$mode" in
    apply) apply ;;
    --remove) remove_block ;;
    --status) status ;;
    --help | -h) usage ;;
    *) usage >&2; fail "unknown option: $mode (try --help)" ;;
esac
