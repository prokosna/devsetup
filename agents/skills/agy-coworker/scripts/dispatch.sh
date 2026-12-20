#!/usr/bin/env bash
# Delegates a Work Order to agy as an Implementer. The Implementer edits the tree but must never commit.
set -uo pipefail
. "$(dirname "$0")/lib.sh"

MODEL=${AGY_IMPLEMENTER_MODEL:-gemini-helium-medium}
LOG=""
usage() {
	cat >&2 <<USAGE
usage: dispatch.sh [-l <log-file>] [-m <model>] <work-order-file>
  -m  model (default $MODEL; env AGY_IMPLEMENTER_MODEL). gemini-helium-high for harder work.
  env AGY_TIMEOUT (default $AGY_TIMEOUT); must cover the gates the Work Order asks it to run.
USAGE
	exit 2
}
while getopts "l:m:h" opt; do
	case $opt in l) LOG=$OPTARG ;; m) MODEL=$OPTARG ;; *) usage ;; esac
done
shift $((OPTIND - 1))
[ $# -eq 1 ] || usage
ORDER=$(realpath "$1")
[ -n "$LOG" ] && LOG=$(realpath -m "$LOG")
[ -f "$ORDER" ] || { echo "$ORDER: work order not found" >&2; exit 1; }
require_agy_and_repo
[ -z "$LOG" ] && LOG="$(mktemp -d "${TMPDIR:-/tmp}/agy-dispatch.XXXXXX")/agy.log"

snapshot_tree
tree_before=$(fingerprint)
# Commits reachable from HEAD and not from the upstream: a mid-run fetch/merge then doesn't read as an Implementer commit.
upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)
[ -z "$upstream" ] && for ref in origin/HEAD origin/main origin/master; do git rev-parse --verify -q "$ref" >/dev/null && upstream=$ref && break; done
own_commits() { if [ -n "$upstream" ]; then git log --format=%H HEAD --not "$upstream"; else git rev-parse HEAD; fi; }
commits_before=$(own_commits)

echo "dispatch: model=$MODEL timeout=$AGY_TIMEOUT order=$ORDER log=$LOG" >&2
run_agy "$LOG" --model "$MODEL" --add-dir "$ROOT" --add-dir "$(dirname "$ORDER")" \
	--print="$(printf 'You are the Implementer for the Work Order below, working in %s. Edit files and run commands as needed. NEVER commit, push, or change branches. End with a report: files changed, commands run and their results, anything left undone or uncertain.\n\n' "$ROOT"; cat "$ORDER")"
status=$?

fail=0
new_commits=$(comm -13 <(printf '%s\n' "$commits_before" | sort) <(own_commits | sort) | grep -v '^$')
if [ -n "$new_commits" ]; then
	echo "FAILED: the Implementer committed (it must not). Inspect and undo as appropriate:" >&2
	for c in $new_commits; do git log --oneline -1 "$c" >&2; done
	fail=1
fi
check_agy_log "$LOG" "$status" || fail=1
if [ "$(fingerprint)" = "$tree_before" ] && [ -z "$(new_untracked_files)" ]; then
	echo "NOTE: tree unchanged; the Implementer produced no edits." >&2
else
	echo "tree changed:" >&2; git status --short >&2
fi
echo "dispatch: log $LOG" >&2
tail -n 80 "$LOG"
exit $fail
