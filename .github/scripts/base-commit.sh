#!/usr/bin/env bash
# Prints the commit that a change should be compared with.
#
# Usage: base-commit.sh
#
# For a pull request, where it forked from its base branch; for a push, the commit the branch
# was at before, or the commit before the one pushed when there is no such thing (a new branch
# or a force-push). The environment is what GitHub Actions sets: EVENT (GITHUB_EVENT_NAME by
# default), PR_BASE (the pull request's base sha) and BEFORE (the push's before).
#
# Meant for CI (.github/workflows/lint.yml), with the whole history checked out.
set -euo pipefail

event=${EVENT:-${GITHUB_EVENT_NAME:-}}
if [[ $event == pull_request ]]; then
    git merge-base "${PR_BASE:?PR_BASE is not set}" HEAD
    exit 0
fi

before=${BEFORE:-}
if [[ -z $before || $before =~ ^0+$ ]] || ! git merge-base --is-ancestor "$before" HEAD 2>/dev/null; then
    before=$(git rev-parse HEAD^)
fi
echo "$before"
