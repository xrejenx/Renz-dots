#!/usr/bin/env bash
# sddm-outputs.sh [SYSFS_ROOT] — the screens the login screen can go on.
#
#   sddm-outputs.sh [SYSFS_ROOT]   the connected outputs, one per line, in the order the
#                                  kernel lists them: HDMI-A-1, eDP-1, ... SYSFS_ROOT (/sys
#                                  by default) stands in for /sys, to try it on a copy
#   sddm-outputs.sh --current      the one the greeter is set to, or nothing when it is left
#                                  to show on every screen
#
# needs no root: the kernel says which connectors have something attached
# (class/drm/card*-*/status in sysfs), and install-theme.sh keeps the chosen name beside the
# installed theme, in greeter-output.conf. the installer offers the first list to pick from
# and the login screen's settings page shows both. CAELESTIA_SDDM_THEME_DIR names another
# installed theme, again for trying it on a copy.

set -euo pipefail

THEME_DIR="${CAELESTIA_SDDM_THEME_DIR:-/usr/share/sddm/themes/novae}"

if [[ ${1:-} == --current ]]; then
    conf="$THEME_DIR/greeter-output.conf"
    [[ -r $conf ]] || exit 0
    # the last line wins, as it does in sddm's own files
    sed -n 's/^[[:space:]]*output[[:space:]]*=[[:space:]]*//p' "$conf" | tail -1 | tr -d '[:space:]'
    exit 0
fi

sys="${1:-/sys}"
for d in "$sys"/class/drm/card[0-9]*-*; do
    [[ -f $d/status ]] || continue
    # "unknown" (a panel or a capture card that cannot say) is not a screen to pick
    [[ $(<"$d/status") == connected ]] || continue
    printf '%s\n' "${d##*/}"
done
