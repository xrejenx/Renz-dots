#!/usr/bin/env bash
#
# bootstrap.sh — one-line installer: clones Renz-dots and hands off to install.sh, which
# builds the lib, the cli and the shell from that same checkout.
#
# Usage (from anywhere, needs nothing checked out first):
#   curl -fsSL https://raw.githubusercontent.com/xrejenx/Renz-dots/main/bootstrap.sh | bash
#
# Pass install.sh's own flags through after --:
#   curl -fsSL .../bootstrap.sh | bash -s -- -y
#   curl -fsSL .../bootstrap.sh | bash -s -- --install-deps false
#
# This script does nothing but clone the repo and exec its install.sh (see install.sh
# --help for what that does) - kept deliberately tiny and separate from install.sh so a
# curl | bash of it can't run anything else, and so install.sh keeps working exactly the
# same whether you get to it through this script or a manual git clone.

set -euo pipefail

REPO_URL="https://github.com/xrejenx/Renz-dots.git"
# One repository for everything: the dotfiles at its root, the shell in shell/, the lib in
# lib/, the cli in cli/ and the plugins in plugins/, all built from this one checkout
DEST="Renz-dots"
# an earlier run's copy, from before the project was renamed
if [[ ! -e $DEST && -d cykler-caelestia-dotfiles/.git ]]; then
    DEST="cykler-caelestia-dotfiles"
fi

# Same checks install.sh itself makes, done here too so a clone (the assets folder alone
# makes this a real download) isn't wasted on a machine that was going to fail anyway.
if command -v pacman >/dev/null; then
    # -S, not -Syu: an install is not a system upgrade. Only what is missing is installed, from
    # the package list the machine already has, so nothing else is downloaded or changed. When
    # that list is too old for the mirrors (pacman then says a file could not be found, 404),
    # update by hand first: sudo pacman -Syu
    PKG_INSTALL=(sudo pacman -S --needed --noconfirm)
elif command -v dnf >/dev/null; then
    PKG_INSTALL=(sudo dnf install -y)
else
    echo "This project supports Arch Linux (and derivatives) and Fedora." >&2
    exit 1
fi
[[ $EUID -ne 0 ]] || { echo "Run this as your normal user, not root (sudo is used where needed)." >&2; exit 1; }
command -v git >/dev/null || "${PKG_INSTALL[@]}" git

if [[ -d "$DEST" ]]; then
    [[ -d "$DEST/.git" ]] || { echo "./$DEST already exists and isn't a git checkout - move it aside first." >&2; exit 1; }
    # An earlier run's copy would otherwise install whatever was current back then. Brought up
    # to date only when that is safe: nothing changed in it by hand, and a plain fast-forward.
    if [[ -n $(git -C "$DEST" status --porcelain 2>/dev/null) ]]; then
        echo "Found an existing checkout at ./$DEST with local changes, using it as-is."
    elif git -C "$DEST" pull --ff-only --quiet 2>/dev/null; then
        echo "Found an existing checkout at ./$DEST, updated it."
    else
        echo "Found an existing checkout at ./$DEST but could not update it, using it as-is."
    fi
else
    git clone "$REPO_URL" "$DEST"
fi

cd "$DEST"

# Piped into bash, this script's own text is this process's stdin, so by the time it gets
# here stdin is at EOF rather than connected to the terminal - install.sh's confirmation
# prompts need the real thing. Reattach it when one is actually available (it won't be
# under CI or another non-interactive caller, which is what --yes is for).
if ( : < /dev/tty ) 2>/dev/null; then
    exec ./install.sh "$@" < /dev/tty
else
    exec ./install.sh "$@"
fi
