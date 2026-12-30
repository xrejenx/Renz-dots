#!/usr/bin/env bash
# install-theme.sh [dest] [--fingerprint | --no-fingerprint] [--no-network]
# [--current] [--wayland | --x11] [--output NAME]
# — installs novae's sddm theme. needs root: install.sh
# runs it through sudo, and running it by hand updates the theme alone.
# --fingerprint lets the login screen take a fingerprint (two lines in
# /etc/pam.d/sddm), --no-fingerprint takes them out; without either, pam is
# left as it is. --no-network takes out the timer that tells the greeter which
# wi-fi it is on. --current also makes it the theme sddm shows.
# --wayland draws the login screen on wayland, hosted by labwc; --x11 goes back
# to sddm's own x11 greeter. without either it stays as it was set.
# --output NAME is the one screen the login screen is drawn on (a name from
# sddm-outputs.sh), and --output "" every screen again; without it the choice
# stays as it was. the screen is chosen for wayland only: the x11 greeter shows
# on every screen, as it always has.
#
# root owns the theme. the one writable part is users/, sticky and
# world-writable like /tmp, where each account's sync-sddm.sh keeps its own
# wallpaper and palette, so the greeter can wear whoever is picked.

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST=/usr/share/sddm/themes/novae
FINGER=""
NETWORK=on
CURRENT=0
DISPLAY=""
DISPLAY_ASKED=0
OUTPUT=""
OUTPUT_SET=0
while (($#)); do
    case $1 in
        --fingerprint) FINGER=on ;;
        --no-fingerprint) FINGER=off ;;
        --no-network) NETWORK=off ;;
        --current) CURRENT=1 ;;
        --wayland) DISPLAY=wayland; DISPLAY_ASKED=1 ;;
        --x11) DISPLAY=x11; DISPLAY_ASKED=1 ;;
        --output)
            if (($# < 2)); then
                echo "install-theme.sh: --output needs a name (sddm-outputs.sh lists them), or \"\" for every screen" >&2
                exit 1
            fi
            OUTPUT=$2
            OUTPUT_SET=1
            shift ;;
        *) DEST=$1 ;;
    esac
    shift
done
if [[ $OUTPUT_SET -eq 1 && -n $OUTPUT && ! $OUTPUT =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "install-theme.sh: not a screen name: $OUTPUT (sddm-outputs.sh lists them)" >&2
    exit 1
fi
# overridable so the pam and theme edits can be tried on a copy
PAM_SDDM="${CAELESTIA_PAM_SDDM:-/etc/pam.d/sddm}"
SDDM_CONF_D="${CAELESTIA_SDDM_CONF_D:-/etc/sddm.conf.d}"
# the account sddm runs the greeter as: labwc reads its configuration from its
# home, which is /var/lib/sddm wherever sddm's package says so
SDDM_HOME="${CAELESTIA_SDDM_HOME:-}"
if [[ -z $SDDM_HOME ]]; then
    SDDM_HOME=$(getent passwd sddm 2>/dev/null | cut -d: -f6 || true)
    SDDM_HOME=${SDDM_HOME:-/var/lib/sddm}
fi
SDDM_ACCOUNT=0
if getent passwd sddm >/dev/null 2>&1; then
    SDDM_ACCOUNT=1
fi
LABWC_CONF="$SDDM_HOME/.config/labwc"
LABWC_AUTOSTART="$LABWC_CONF/autostart"
LABWC_MARKER="# written by novae's install-theme.sh"
WRAPPER="$DEST/greeter-compositor.sh"
WAYLAND_CONF="$SDDM_CONF_D/zz-novae-wayland.conf"
OUTPUT_CONF="$DEST/greeter-output.conf"

# sddm reads /etc/sddm.conf first and then conf.d/*.conf in name order, so the
# last file to set a key is the one that counts
conf_files_except() {
    ls "$SDDM_CONF_D"/*.conf 2>/dev/null | grep -vx "$1" || true
}
setting_elsewhere() {
    local files=()
    mapfile -t files < <(conf_files_except "$2")
    grep -ls "$1" /etc/sddm.conf "${files[@]}" 2>/dev/null || true
}
display_server() {
    local f line
    for f in /etc/sddm.conf "$SDDM_CONF_D"/*.conf; do
        [[ -f $f ]] || continue
        line=$(sed -n '/^\[General\]/,/^\[/s/^[[:space:]]*DisplayServer=//p' "$f" | tail -1 | tr -d '[:space:]')
        [[ -n $line ]] && printf '%s' "$line"
    done
}

# not asked: it stays as it was set. ours is the file written below; a wayland
# greeter set up by hand is honoured the same way
if [[ -z $DISPLAY ]]; then
    if [[ -f $WAYLAND_CONF || $(display_server) == wayland ]]; then
        DISPLAY=wayland
    else
        DISPLAY=x11
    fi
fi

if [[ $EUID -ne 0 ]]; then
    echo "install-theme.sh: needs root, run it with sudo" >&2
    exit 1
fi

# NOTE(fork): the theme was called cykler-caelestia before the project was renamed. An install
# under that name is carried over: what it was set to is kept, and its files go once this one
# is in place
OLD_THEME="$(dirname "$DEST")/cykler-caelestia"
OLD_THEME_CONF="$SDDM_CONF_D/zz-cykler-caelestia.conf"
OLD_FP_BEGIN="# >>> cykler-caelestia: fingerprint login"
OLD_FP_END="# <<< cykler-caelestia: fingerprint login"
MIGRATE=0
if [[ $(basename "$DEST") == novae ]]; then
    MIGRATE=1
    if grep -qs '^[[:space:]]*Current=cykler-caelestia[[:space:]]*$' "$OLD_THEME_CONF"; then
        CURRENT=1
    fi
    if [[ -z $FINGER ]] && grep -qs "^$OLD_FP_BEGIN" "$PAM_SDDM"; then
        FINGER=on
    fi
fi

install -d -m755 "$DEST"
cp -r "$SRC/sddm/novae/." "$DEST/"

# the greeter runs as its own user, so the font it draws in rides along with
# the theme rather than in anyone's home
install -Dm644 "$SRC/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf" \
    "$DEST/fonts/GoogleSansFlex.ttf"
install -Dm644 "$SRC/assets/google-sans-flex/LICENSE" "$DEST/fonts/LICENSE"

# a shared background.jpg predates users/: one account's wallpaper, shown for
# everyone else. an account that has not painted yet gets a flat surface
rm -f "$DEST/background.jpg"

# -h, so a planted link changes nothing else
find "$DEST" -path "$DEST/users" -prune -o -exec chown -h root:root {} +
# the list of screens, for the settings page's picker; it reads sysfs and the
# file below only
install -Dm755 "$SRC/sddm/sddm-outputs.sh" "$DEST/sddm-outputs.sh"

# ── the one screen the login screen is drawn on ────────────────────────────
# kept beside the theme where sddm-outputs.sh --current and the settings page
# can read it without root (the sddm account's own home is closed to them)
if [[ -r $OUTPUT_CONF ]]; then
    now=$(sed -n 's/^[[:space:]]*output[[:space:]]*=[[:space:]]*//p' "$OUTPUT_CONF" | tail -1 | tr -d '[:space:]')
else
    now=""
fi
if [[ $OUTPUT_SET -eq 1 ]]; then
    if [[ -n $OUTPUT && " $( "$SRC/sddm/sddm-outputs.sh" | tr '\n' ' ')" != *" $OUTPUT "* ]]; then
        echo "install-theme.sh: $OUTPUT is not connected right now; until it is, the login screen shows on every screen" >&2
    fi
    if [[ -z $OUTPUT ]]; then
        rm -f "$OUTPUT_CONF"
    else
        printf '%s\n' \
            "# written by novae's install-theme.sh: the one screen the login screen is drawn on," \
            "# when the greeter runs on wayland. every screen: --output \"\". sddm-outputs.sh lists them" \
            "output=$OUTPUT" > "$OUTPUT_CONF"
        chmod 644 "$OUTPUT_CONF"
    fi
else
    OUTPUT=$now
fi

# the greeter decodes a live wallpaper in software rather than waking every
# hardware decoder (~3s, and a hybrid laptop's dGPU lit at the login screen),
# and qml may only read sysfs for the glance chips with QML_XHR_ALLOW_FILE_READ.
# on wayland the greeter has to be a layer surface across the whole screen
# rather than a window the compositor could place or decorate.
# a GreeterEnvironment set anywhere else is left alone, since this would replace it
GREETER_CONF="$SDDM_CONF_D/caelestia-greeter.conf"
GREETER_ENV="QT_FFMPEG_DECODING_HW_DEVICE_TYPES=,QT_FFMPEG_ENCODING_HW_DEVICE_TYPES=,QML_XHR_ALLOW_FILE_READ=1"
if [[ $DISPLAY == wayland ]]; then
    GREETER_ENV+=",QT_WAYLAND_SHELL_INTEGRATION=layer-shell"
fi
greeter_env_elsewhere=$(setting_elsewhere '^[[:space:]]*GreeterEnvironment=.' "$GREETER_CONF")
if [[ -z $greeter_env_elsewhere ]]; then
    install -d -m755 "$SDDM_CONF_D"
    printf '%s\n' \
        "# written by novae's install-theme.sh: the greeter decodes the live" \
        "# wallpaper in software rather than waking every GPU to look for a decoder," \
        "# and reads the battery and the network state for its chips" \
        "[General]" \
        "GreeterEnvironment=$GREETER_ENV" \
        > "$GREETER_CONF"
    chmod 644 "$GREETER_CONF"
elif [[ $DISPLAY == wayland ]]; then
    echo "install-theme.sh: GreeterEnvironment is set elsewhere and is left alone; add QT_WAYLAND_SHELL_INTEGRATION=layer-shell to it, or the greeter opens as an ordinary window:" >&2
    while IFS= read -r f; do echo "  $f"; done <<< "$greeter_env_elsewhere" >&2
fi

if [[ -L "$DEST/users" || ( -e "$DEST/users" && ! -d "$DEST/users" ) ]]; then
    rm -f "$DEST/users"
fi
if [[ $MIGRATE == 1 && ! -e $DEST/users && -d $OLD_THEME/users && ! -L $OLD_THEME/users ]]; then
    cp -a "$OLD_THEME/users" "$DEST/users"
fi
install -d "$DEST/users"
chown root:root "$DEST/users"
chmod 1777 "$DEST/users"

# every account sddm would list gets its directory now, so no other account
# can take the name first
UID_LO=$(awk '$1 == "UID_MIN" { print $2 }' /etc/login.defs 2>/dev/null || true)
UID_HI=$(awk '$1 == "UID_MAX" { print $2 }' /etc/login.defs 2>/dev/null || true)
UID_LO=${UID_LO:-1000}
UID_HI=${UID_HI:-60000}
getent passwd | while IFS=: read -r name _ uid gid _; do
    (( uid >= UID_LO && uid <= UID_HI )) || continue
    dir="$DEST/users/$name"
    if [[ -L "$dir" || ( -e "$dir" && ! -d "$dir" ) ]]; then
        rm -f "$dir"
    fi
    install -d -m755 "$dir"
    chown -R -h "$uid:$gid" "$dir"
done

# a fingerprint at the login screen. sddm checks one attempt at a time through
# its own pam service: a typed password goes first, an empty one reaches the
# reader and ends at pam_deny so faillock never counts it. marked, so it comes out again
FP_HELPER="$DEST/pam-empty-password"
install -Dm755 "$SRC/sddm/pam-empty-password" "$FP_HELPER"
FP_BEGIN="# >>> novae: fingerprint login"
FP_END="# <<< novae: fingerprint login"
pam_module() {
    local d
    for d in /usr/lib/security /usr/lib64/security /lib/security /lib/x86_64-linux-gnu/security; do
        [[ -e "$d/$1" ]] && return 0
    done
    return 1
}
if [[ $FINGER == off && -f "$PAM_SDDM" ]]; then
    sed -i "/^$OLD_FP_BEGIN/,/^$OLD_FP_END/d" "$PAM_SDDM"
    sed -i "/^$FP_BEGIN/,/^$FP_END/d" "$PAM_SDDM"
elif [[ $FINGER == on && -f "$PAM_SDDM" ]]; then
    if ! pam_module pam_fprintd.so; then
        echo "install-theme.sh: pam_fprintd.so is not installed (fprintd), leaving $PAM_SDDM alone" >&2
    else
        [[ -e "$PAM_SDDM.caelestia-backup" ]] || cp -p "$PAM_SDDM" "$PAM_SDDM.caelestia-backup"
        sed -i "/^$OLD_FP_BEGIN/,/^$OLD_FP_END/d" "$PAM_SDDM"
        sed -i "/^$FP_BEGIN/,/^$FP_END/d" "$PAM_SDDM"
        awk -v begin="$FP_BEGIN" -v end="$FP_END" -v helper="$FP_HELPER" '
            !done && /^[[:space:]]*-?auth[[:space:]]/ {
                print begin " (install-theme.sh --no-fingerprint takes it out)"
                print "auth        [success=3 new_authtok_reqd=3 default=ignore]  pam_unix.so try_first_pass likeauth nullok nodelay"
                print "auth        [success=ignore default=2]  pam_exec.so quiet expose_authtok " helper
                print "auth        sufficient  pam_fprintd.so max-tries=1 timeout=10"
                print "auth        [default=die]  pam_deny.so"
                print end
                done = 1
            }
            { print }
        ' "$PAM_SDDM" > "$PAM_SDDM.caelestia-tmp"
        cat "$PAM_SDDM.caelestia-tmp" > "$PAM_SDDM"
        rm -f "$PAM_SDDM.caelestia-tmp"
    fi
fi

# ── what the greeter cannot read for itself ────────────────────────────────
# the name of the wi-fi and the strength of the link are in neither sysfs nor
# /proc, and a greeter may only read files. a root timer writes them into /run
# every twenty seconds, where the chip picks them up; --no-network takes it
# out again and the chip is left knowing only whether wi-fi is up at all
NET_PROBE="$DEST/net-probe.sh"
NET_UNIT="${CAELESTIA_SYSTEMD_DIR:-/etc/systemd/system}/caelestia-sddm-net.service"
NET_TIMER="${CAELESTIA_SYSTEMD_DIR:-/etc/systemd/system}/caelestia-sddm-net.timer"
if [[ $NETWORK == off ]]; then
    rm -f "$NET_PROBE"
    if command -v systemctl >/dev/null && [[ -e $NET_TIMER ]]; then
        systemctl disable --now caelestia-sddm-net.timer >/dev/null 2>&1 || true
        rm -f "$NET_UNIT" "$NET_TIMER"
        systemctl daemon-reload || true
    else
        rm -f "$NET_UNIT" "$NET_TIMER"
    fi
    echo "install-theme.sh: the wi-fi name and signal are left out"
else
    install -Dm755 "$SRC/sddm/net-probe.sh" "$NET_PROBE"
    if command -v systemctl >/dev/null; then
        install -d -m755 "$(dirname "$NET_UNIT")"
        printf '%s\n' \
            "# written by novae's install-theme.sh" \
            "[Unit]" \
            "Description=Wi-Fi name and signal for the novae login screen" \
            "ConditionPathExists=$NET_PROBE" \
            "" \
            "[Service]" \
            "Type=oneshot" \
            "RuntimeDirectory=caelestia-sddm" \
            "RuntimeDirectoryMode=0755" \
            "RuntimeDirectoryPreserve=yes" \
            "ExecStart=$NET_PROBE /run/caelestia-sddm/net.conf" \
            > "$NET_UNIT"
        printf '%s\n' \
            "# written by novae's install-theme.sh" \
            "[Unit]" \
            "Description=Keep the login screen's wi-fi chip current" \
            "" \
            "[Timer]" \
            "OnBootSec=5s" \
            "OnUnitActiveSec=20s" \
            "AccuracySec=5s" \
            "" \
            "[Install]" \
            "WantedBy=timers.target" \
            > "$NET_TIMER"
        chmod 644 "$NET_UNIT" "$NET_TIMER"
        systemctl daemon-reload
        systemctl enable --now caelestia-sddm-net.timer >/dev/null
    else
        echo "install-theme.sh: no systemctl here, so nothing will keep /run/caelestia-sddm/net.conf current -- the wi-fi chip will show only whether wi-fi is up" >&2
    fi
fi

# ── which display server draws it, and on which screen ─────────────────────
# sddm's own greeter is an x11 window on every screen. on wayland it is a layer
# surface inside a compositor sddm starts for it, and which screens that
# compositor enables is the only way to say where the login screen goes: sddm
# has no option for it. the compositor is our greeter-compositor.sh, labwc with
# its configuration under the sddm account's home, and that configuration is one
# autostart file -- labwc's rc.xml has nothing about screens -- which wlr-randr
# fills in: the chosen screen at 0,0, every other one off, as soon as labwc is
# up. it belongs to this greeter alone, so the session that follows starts with
# every screen on. a CompositorCommand set elsewhere is left alone
if [[ $DISPLAY == wayland ]]; then
    compositor=""
    elsewhere=$(setting_elsewhere '^[[:space:]]*CompositorCommand=.' "$WAYLAND_CONF")
    if [[ -n $elsewhere ]]; then
        echo "install-theme.sh: CompositorCommand is set elsewhere and is left alone; the screen choice applies to labwc only:" >&2
        while IFS= read -r f; do echo "  $f"; done <<< "$elsewhere" >&2
    else
        if ! command -v labwc >/dev/null 2>&1; then
            echo "install-theme.sh: the wayland login screen needs labwc to host it (and wlr-randr to choose its screen); install labwc, or go back with --x11" >&2
            exit 1
        fi
        compositor="$WRAPPER"
    fi
    if [[ -n $OUTPUT ]] && ! command -v wlr-randr >/dev/null 2>&1; then
        echo "install-theme.sh: wlr-randr is not installed, so the login screen cannot be kept to $OUTPUT and shows on every screen" >&2
    fi
    install -Dm755 "$SRC/sddm/greeter-compositor.sh" "$WRAPPER"
    install -d -m755 "$SDDM_CONF_D"
    {
        printf '%s\n' \
            "# written by novae's install-theme.sh. named to sort last: sddm lets the last" \
            "# conf.d file to set a key win. the login screen on wayland, back on its own x11" \
            "# greeter with: install-theme.sh --x11" \
            "[General]" \
            "DisplayServer=wayland"
        if [[ -n $compositor ]]; then
            printf '%s\n' "" "[Wayland]" "CompositorCommand=$compositor"
        fi
    } > "$WAYLAND_CONF"
    chmod 644 "$WAYLAND_CONF"
    elsewhere=$(setting_elsewhere '^[[:space:]]*DisplayServer=.' "$WAYLAND_CONF")
    if [[ -n $elsewhere ]]; then
        echo "install-theme.sh: these also say which display server draws the greeter, and this one now outranks them:" >&2
        while IFS= read -r f; do echo "  $f"; done <<< "$elsewhere" >&2
    fi
    if [[ -n $OUTPUT ]]; then
        install -d -m755 "$SDDM_HOME/.config" "$LABWC_CONF"
        {
            printf '%s\n' \
                "#!/bin/sh" \
                "$LABWC_MARKER. labwc runs this as the sddm user once it is up, from the" \
                "# directory greeter-compositor.sh in the theme names: the login screen is drawn" \
                "# on one screen, $OUTPUT at 0,0, and every other one is switched off until the" \
                "# session takes over. if $OUTPUT is not connected nothing is touched: the login" \
                "# screen then shows on every screen rather than on none." \
                "output=$OUTPUT"
            cat <<'EOF'
randr=$(command -v wlr-randr 2>/dev/null) || exit 0
# every screen the compositor has: wlr-randr lists them as `NAME "description"`
connected=$("$randr" 2>/dev/null | awk 'NF && !/^[ \t]/ { print $1 }' | tr '\n' ' ') || exit 0
case " $connected " in
    *" $output "*) ;;
    *) exit 0 ;;
esac
# one request, so no state in between is ever shown
set -- --output "$output" --pos 0,0
for screen in $connected; do
    [ "$screen" = "$output" ] || set -- "$@" --output "$screen" --off
done
# a compositor still coming up may refuse the first
for _ in 1 2 3; do
    "$randr" "$@" && exit 0
    sleep 1
done
EOF
        } > "$LABWC_AUTOSTART"
        chmod 644 "$LABWC_AUTOSTART"
        if [[ $SDDM_ACCOUNT -eq 1 ]]; then
            chown -h sddm: "$SDDM_HOME/.config" "$LABWC_CONF" "$LABWC_AUTOSTART"
        else
            echo "install-theme.sh: there is no sddm account yet, so $LABWC_AUTOSTART is left to root" >&2
        fi
    elif grep -qsF "$LABWC_MARKER" "$LABWC_AUTOSTART"; then
        rm -f "$LABWC_AUTOSTART"
        rmdir "$LABWC_CONF" 2>/dev/null || true
    fi
elif [[ $DISPLAY_ASKED -eq 1 ]]; then
    rm -f "$WAYLAND_CONF"
    if grep -qsF "$LABWC_MARKER" "$LABWC_AUTOSTART"; then
        rm -f "$LABWC_AUTOSTART"
        rmdir "$LABWC_CONF" 2>/dev/null || true
    fi
    # the wrapper goes too, unless something still points at it
    if ! grep -qsF "$WRAPPER" /etc/sddm.conf "$SDDM_CONF_D"/*.conf 2>/dev/null; then
        rm -f "$WRAPPER"
    fi
fi

# the greeter offers a fingerprint only where pam takes one, this edit or the
# machine's own
FP_ON=false
if [[ -f "$PAM_SDDM" ]] && grep -qE '^[[:space:]]*-?auth[[:space:]].*pam_fprintd\.so' "$PAM_SDDM"; then
    FP_ON=true
fi
printf '\n# set by install-theme.sh: whether /etc/pam.d/sddm takes a fingerprint\nfingerprintLogin=%s\n' "$FP_ON" >> "$DEST/theme.conf"

# NOTE(fork): which theme sddm shows. sddm reads /etc/sddm.conf first and then
# /etc/sddm.conf.d/*.conf in name order, so the LAST file to set Current wins --
# the opposite of what lucid's installer assumed. On a machine that already has
# a conf.d file naming another caelestia theme, writing to /etc/sddm.conf would
# be silently overridden by it, so the line goes in a conf.d file named to sort
# last instead.
if [[ $CURRENT -eq 1 ]]; then
    name=$(basename "$DEST")
    install -d -m755 "$SDDM_CONF_D"
    THEME_CONF="$SDDM_CONF_D/zz-novae.conf"
    printf '%s\n' \
        "# written by novae's install-theme.sh. named to sort last:" \
        "# sddm lets the last conf.d file to set Current win" \
        "[Theme]" \
        "Current=$name" \
        > "$THEME_CONF"
    chmod 644 "$THEME_CONF"
    if [[ $MIGRATE == 1 ]]; then
        rm -f "$OLD_THEME_CONF"
    fi

    # anything else still naming a theme is worth saying out loud rather than
    # leaving someone to wonder why the greeter did not change
    others=$(grep -ls '^[[:space:]]*Current=' /etc/sddm.conf "$SDDM_CONF_D"/*.conf 2>/dev/null | grep -vx "$THEME_CONF" || true)
    if [[ -n "$others" ]]; then
        echo "install-theme.sh: these also set a theme, and this one now outranks them:" >&2
        printf '  %s\n' $others >&2
    fi
fi

# the old copy goes only when it is ours and nothing still points at it
if [[ $MIGRATE == 1 && ! -L $OLD_THEME ]] && grep -qs '^Name=cykler-caelestia$' "$OLD_THEME/metadata.desktop" \
    && ! grep -qsF "$OLD_THEME/" "$PAM_SDDM" \
    && ! grep -qs '^[[:space:]]*Current=cykler-caelestia[[:space:]]*$' /etc/sddm.conf "$SDDM_CONF_D"/*.conf; then
    rm -rf "$OLD_THEME"
    echo "install-theme.sh: replaced the theme's old copy at $OLD_THEME"
fi

echo "install-theme.sh: installed to $DEST"
