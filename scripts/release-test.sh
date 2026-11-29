#!/usr/bin/env bash
# release.sh does nothing live without --yes (development/WORKFLOW.md,
# "Scripts that act on live systems need --yes"). These stop before Docker,
# git or the network are touched.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

failures=0
# expect STATUS TEXT ARGS...: release.sh ARGS exits STATUS and says TEXT
expect() {
    local status=$1 says=$2; shift 2
    out=$(./release.sh "$@" 2>&1); got=$?
    if [[ $got == "$status" && $out == *"$says"* ]]; then echo "ok: release.sh $*"
    else echo "FAIL: release.sh $* exited $got, said: $out"; failures=$((failures + 1)); fi
}

expect 1 "Nothing changed. Add --dry-run to preview, or --yes to go ahead and publish."
expect 2 "Pick one: --dry-run or --yes." --yes --dry-run
expect 2 "Unknown option: --push" --push
exit $((failures > 0))
