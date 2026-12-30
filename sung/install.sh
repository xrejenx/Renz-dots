#!/usr/bin/env bash
#
# install.sh -- puts the latest release of Sung (https://github.com/yappologistic/Sung), a
# native YouTube Music player, under ~/.local, the way its own install.sh does. manifest.toml
# runs it after its runtime packages are in (post_enable, post_update), so it is run again on
# every update: it only downloads when the release is newer than what is there.
#
# The release names its files sung-next-<version>-linux-x86_64.tar.gz, and publishes the
# checksums beside them (SHA256SUMS); the archive is checked against them when they are there.

set -euo pipefail

API="https://api.github.com/repos/yappologistic/Sung/releases/latest"
bin="${HOME}/.local/bin/sung-next"
meta="${XDG_DATA_HOME:-$HOME/.local/share}/metainfo/io.github.yappologistic.sung-next.metainfo.xml"

# The version that is installed, which the program reports itself, or else its metainfo
have=""
if [[ -x $bin ]]; then
    have=$("$bin" --version 2>/dev/null | awk '{print $NF}')
    [[ -n $have ]] || have=$(sed -n 's/.*<release version="\([^"]*\)".*/\1/p' "$meta" 2>/dev/null | head -n1)
fi

if ! release=$(curl -fsSL --max-time 30 -H 'Accept: application/vnd.github+json' "$API" 2>/dev/null); then
    echo "sung: could not ask GitHub which release is the latest; keeping Sung ${have:-absent}" >&2
    exit 1
fi
# the version, the archive's name and where it is downloaded from
if ! read -r ver tarball url < <(python3 -c 'import json, sys
r = json.load(sys.stdin)
v = r["tag_name"].lstrip("v")
for a in r.get("assets", []):
    if a["name"] == f"sung-next-{v}-linux-x86_64.tar.gz":
        print(v, a["name"], a["browser_download_url"])
        break' <<< "$release"); then
    echo "sung: the latest release has no sung-next-<version>-linux-x86_64.tar.gz" >&2
    exit 1
fi
[[ -n ${ver:-} && -n ${url:-} ]] || { echo "sung: the latest release has no Linux x86_64 archive" >&2; exit 1; }
if [[ $have == "$ver" ]]; then
    echo "sung: Sung $ver is already installed"
    exit 0
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/novae-sung.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
echo "==> Installing Sung $ver${have:+ (Sung $have is there now)}"
curl -fsSL --max-time 600 -o "$tmp/$tarball" "$url"

# the checksums, when the release publishes them: the archive's line, checked on its own
sums=$(python3 -c 'import json, sys
for a in json.load(sys.stdin).get("assets", []):
    if "sha256" in a["name"].lower():
        print(a["browser_download_url"])
        break' <<< "$release")
if [[ -n $sums ]] && curl -fsSL --max-time 60 -o "$tmp/sums" "$sums" 2>/dev/null; then
    grep -F " $tarball" "$tmp/sums" > "$tmp/check" || { echo "sung: the checksum file says nothing about $tarball" >&2; exit 1; }
    (cd "$tmp" && sha256sum --check --quiet check) || { echo "sung: $tarball does not match its published checksum" >&2; exit 1; }
else
    echo "sung: the release publishes no checksum to check $tarball against"
fi

tar -xzf "$tmp/$tarball" -C "$tmp"
dir=$(echo "$tmp"/sung-next-*-linux-x86_64)
[[ -d $dir && -f $dir/install.sh ]] || { echo "sung: the archive has no install.sh" >&2; exit 1; }
# its own installer, under ~/.local like the release's instructions
bash "$dir/install.sh"
