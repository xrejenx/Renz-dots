#!/usr/bin/env bash
# Checks that the C++ files changed since BASE are the way clang-format would write them.
#
# Usage: clang-format-changed.sh [BASE]
#
# Every .cpp, .hpp and .h under lib/, cli/ and shell/ that changed since BASE is compared with
# what clang-format writes, by the .clang-format of its folder. Without BASE, every one of them
# is checked. CLANG_FORMAT is the clang-format to run; its version matters, since clang-format
# changes its mind between releases, so CI installs the one the code is formatted with.
#
# Meant for CI (.github/workflows/lint.yml).
set -uo pipefail

CLANG_FORMAT=${CLANG_FORMAT:-clang-format}
base=${1:-}
export LC_ALL=C

if [[ -n $base ]]; then
    mapfile -t files < <(git diff --name-only --diff-filter=d "$base" HEAD -- lib cli shell | grep -E '\.(cpp|hpp|h)$')
else
    mapfile -t files < <(git ls-files -- lib cli shell | grep -E '\.(cpp|hpp|h)$')
fi
if (( ! ${#files[@]} )); then
    echo "No C++ files to check."
    exit 0
fi

status=0
for f in "${files[@]}"; do
    [[ -f $f ]] || continue
    if ! "$CLANG_FORMAT" --dry-run --Werror "$f" >/dev/null 2>&1; then
        status=1
        echo "::error file=$f::Not formatted: clang-format -i $f"
        "$CLANG_FORMAT" "$f" | diff -u "$f" - | head -20
    fi
done

if (( status )); then
    echo "::error::Run clang-format on the files above"
else
    echo "clang-format: ${#files[@]} C++ files are formatted"
fi
exit "$status"
