#!/usr/bin/env bash
# qmllint over the QML files of the shell, the plugins and the installer.
#
#   qmllint.sh [BASE]
#
# A file qmllint cannot parse fails the check, wherever it is. Beyond that, the files have
# warnings by the thousand (every type of the shell's own C++ plugin is unknown to qmllint until
# it is built, and every unqualified access is one), so warnings do not fail anything; a file
# changed since BASE is linted as it was on BASE too, next to where it is now so the same
# relative imports resolve, and the warnings the change added are reported as annotations.
#
# FILES in KNOWN have not parsed since before this check existed; they are annotations until
# they are fixed, so that the check can be added without a code change.
#
# QMLLINT is the qmllint to run and QML_IMPORT_PATH where Qt's own QML modules are, so that
# QtQuick's types resolve. Meant for CI (.github/workflows/lint.yml).
set -uo pipefail

QMLLINT=${QMLLINT:-qmllint}
QML_IMPORT_PATH=${QML_IMPORT_PATH:-/usr/lib/qt6/qml}
# shell/** does not match a file at the top of shell/, so every tracked file under these, by extension
DIRECTORIES=(shell plugins installer)
KNOWN=(
    "shell/modules/lock/center/InputField.qml: id: char, a reserved word to qmllint"
    "shell/modules/polkit/PasswordShapes.qml: id: char, a reserved word to qmllint"
)
BASE_SUFFIX=.__lint_base__

base=${1:-}
export LC_ALL=C

mapfile -t files < <(git ls-files -- "${DIRECTORIES[@]}" installer.qml | grep '\.qml$')
if (( ! ${#files[@]} )); then
    echo "No QML files to lint."
    exit 0
fi

lint() { "$QMLLINT" -I "$QML_IMPORT_PATH" "$1" 2>&1; }
# the warnings without where they are, so two versions of a file can be compared
messages() { grep '^Warning:' | sed -E 's/^Warning: [^ ]*:[0-9]+:[0-9]+: //' | sort; }

declare -A changed=()
if [[ -n $base ]]; then
    while IFS= read -r f; do changed[$f]=1; done < <(git diff --name-only --diff-filter=d "$base" HEAD -- "${DIRECTORIES[@]}" installer.qml)
fi

status=0
for f in "${files[@]}"; do
    out=$(lint "$f")
    rc=$?
    if (( rc != 0 )) || grep -qE '^Error:' <<< "$out"; then
        known=""
        for k in "${KNOWN[@]}"; do [[ ${k%%:*} == "$f" ]] && known=${k#*:}; done
        if [[ -n $known ]]; then
            echo "::warning file=$f,title=qmllint cannot parse this file::Known, not counted:$known"
        else
            status=1
            echo "::error file=$f,title=qmllint cannot parse this file::qmllint exited $rc"
            grep -vE '^(Info|Warning):' <<< "$out" | head -5
        fi
        continue
    fi
    [[ -n ${changed[$f]:-} ]] || continue

    before=""
    if git cat-file -e "$base:$f" 2>/dev/null; then
        copy="$f$BASE_SUFFIX"
        git show "$base:$f" > "$copy"
        before=$(messages <<< "$(lint "$copy")")
        rm -f "$copy"
    fi
    added=$(comm -13 <(printf '%s\n' "$before") <(messages <<< "$out") | sed '/^$/d')
    if [[ -n $added ]]; then
        echo "::notice file=$f,title=qmllint warnings added by this change::$(head -1 <<< "$added")"
        printf 'qmllint: %s gained %d warning(s):\n' "$f" "$(wc -l <<< "$added")"
        mapfile -t lines <<< "$added"
        printf '    %s\n' "${lines[@]:0:20}"
    fi
done

if (( status )); then
    echo "::error::qmllint could not parse the files above"
else
    echo "qmllint parsed ${#files[@]} QML files"
fi
exit "$status"
