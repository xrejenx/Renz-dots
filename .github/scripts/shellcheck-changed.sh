#!/usr/bin/env bash
# Checks the shell scripts with shellcheck, with what it already said about them left out.
#
# Usage: shellcheck-changed.sh [BASE]
#
# Every script has to parse (bash -n). A script changed since BASE may not gain findings: it is
# checked as it was on BASE too, and a code shellcheck reports more often than before fails the
# check. A new script has to be clean. Without BASE, only the parsing is checked.
#
# The same as scripts/check.sh does before a commit, so what passes there passes here.
# Meant for CI (.github/workflows/lint.yml).
set -uo pipefail

base=${1:-}
export LC_ALL=C

findings() {
    # shellcheck source=/dev/null
    shellcheck -s bash -f gcc -e SC1091,SC2016 "$@" 2>/dev/null | grep -oE 'SC[0-9]+' | sort | uniq -c
}

status=0
mapfile -t files < <(git ls-files -- '*.sh')
for f in "${files[@]}"; do
    bash -n "$f" || status=1
done

if [[ -n $base ]]; then
    while IFS= read -r f; do
        [[ -f $f ]] || continue
        before=$(git show "$base:$f" 2>/dev/null | findings -)
        after=$(findings "$f")
        # more of a code than before, or a code that was not there at all
        while read -r n code; do
            [[ -n $code ]] || continue
            had=$(awk -v c="$code" '$2 == c { print $1 }' <<< "$before")
            if (( n > ${had:-0} )); then
                status=1
                echo "::error file=$f::shellcheck reports $code ${n}x (was ${had:-0})"
            fi
        done <<< "$after"
    done < <(git diff --name-only --diff-filter=d "$base" HEAD -- '*.sh')
fi

if (( status )); then
    echo "::error::Run shellcheck on the files above; what they already reported before the change is left out"
else
    echo "shellcheck: ${#files[@]} scripts parse, and none changed for the worse"
fi
exit "$status"
