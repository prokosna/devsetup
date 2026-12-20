#!/usr/bin/env bash
# Third-party code review of the current change. Read-only (agy plan mode).
set -uo pipefail
. "$(dirname "$0")/lib.sh"

MODEL=${AGY_REVIEW_MODEL:-gemini-4-neon-medium}
INLINE_LIMIT=${AGY_INLINE_LIMIT:-90000}   # bytes; a single argv string is capped at 128KiB on Linux
BASE="" CONTEXT="" OUT=""

usage() {
	cat >&2 <<USAGE
usage: review.sh [-b <base-ref>] [-c <context-file>] [-o <out-file>] [-m <model>]
  -b  diff base (default: merge-base with origin/HEAD, origin/main, origin/master, main or master; else HEAD)
  -c  intent / requirements / focus areas (strongly recommended)
  -o  where to write the review (default: temp dir)
  -m  model (default $MODEL; env AGY_REVIEW_MODEL). Use gemini-4-neon-high for large/risky changes.
  env AGY_TIMEOUT (default $AGY_TIMEOUT)
USAGE
	exit 2
}
while getopts "b:c:o:m:h" opt; do
	case $opt in b) BASE=$OPTARG ;; c) CONTEXT=$OPTARG ;; o) OUT=$OPTARG ;; m) MODEL=$OPTARG ;; *) usage ;; esac
done
[ -n "$CONTEXT" ] && CONTEXT=$(realpath "$CONTEXT")
[ -n "$OUT" ] && OUT=$(realpath -m "$OUT")
require_agy_and_repo
[ -n "$CONTEXT" ] && [ ! -f "$CONTEXT" ] && { echo "$CONTEXT: context file not found" >&2; exit 1; }

if [ -z "$BASE" ]; then
	for ref in origin/HEAD origin/main origin/master main master; do
		git rev-parse --verify -q "$ref" >/dev/null && BASE=$(git merge-base HEAD "$ref" 2>/dev/null) && break
	done
	[ -z "$BASE" ] && BASE=HEAD
fi
git rev-parse --verify -q "$BASE^{commit}" >/dev/null || { echo "bad base ref: $BASE" >&2; exit 1; }

WORK=$(mktemp -d "${TMPDIR:-/tmp}/agy-review.XXXXXX")
DIFF="$WORK/change.diff" LOG="$WORK/agy.log"
[ -z "$OUT" ] && OUT="$WORK/review.md"

git diff --no-color "$BASE" >"$DIFF"
git ls-files --others --exclude-standard -z | while IFS= read -r -d '' f; do
	git diff --no-color --no-index /dev/null "$f" >>"$DIFF"
done
[ -s "$DIFF" ] || { echo "no changes against $BASE; nothing to review" >&2; exit 3; }

snapshot_tree
before=$(fingerprint)
STAT=$(git diff --stat "$BASE"; git ls-files --others --exclude-standard | sed 's/^/ (untracked) /')
diff_bytes=$(wc -c <"$DIFF")

{
	cat <<PROMPT
You are an independent senior reviewer giving a third-party code review of a change in the repository at $ROOT.
Do NOT modify any files. Read the repository freely for context (callers, tests, project docs such as CLAUDE.md / AGENTS.md / CONTEXT.md / docs/adr).

Review for, in priority order:
1. Correctness bugs: logic errors, unhandled edge cases, error handling, concurrency, resource leaks, broken invariants.
2. Security: injection, secrets, authz/authn, unsafe input handling.
3. Violations of the project's documented rules and architecture.
4. Whether the change actually meets the stated intent / requirements.
5. Missing or inadequate tests for the behaviour that changed.
6. Clear maintainability problems (duplication, wrong abstraction level, misleading names). Keep these brief.

Rules:
- Only report issues you can tie to a concrete failure scenario or a concrete rule. No style nitpicks a formatter would fix. No praise.
- Verify each claim against the actual code before reporting it.
- Output in Markdown. For each finding:
  ### [blocker|major|minor|nit] <one-line title>
  - Location: path:line
  - Problem: ...
  - Failure scenario: concrete input/state -> wrong result
  - Suggested fix: ...
- Order findings by severity. If you find nothing worth reporting, output exactly: NO FINDINGS
PROMPT
	[ -n "$CONTEXT" ] && { printf "\n## Author's description of the change\n\n"; cat "$CONTEXT"; }
	printf '\n## Diff base\n\n%s (%s)\n\n## Files changed\n\n```\n%s\n```\n' "$BASE" "$(git log -1 --format='%h %s' "$BASE")" "$STAT"
	if [ "$diff_bytes" -le "$INLINE_LIMIT" ]; then
		printf '\n## Diff\n\n```diff\n'; cat "$DIFF"; printf '```\n'
	else
		printf '\n## Diff\n\nThe diff is %s bytes; read it from %s (and the changed files directly).\n' "$diff_bytes" "$DIFF"
	fi
} >"$WORK/prompt.md"

echo "review: model=$MODEL base=$BASE diff=${diff_bytes}B timeout=$AGY_TIMEOUT workdir=$WORK" >&2
run_agy "$LOG" --model "$MODEL" --mode plan --add-dir "$ROOT" --add-dir "$WORK" --print="$(cat "$WORK/prompt.md")"
status=$?
[ "$OUT" != "$LOG" ] && cp "$LOG" "$OUT"
fail=0
check_agy_log "$LOG" "$status" || fail=1
check_read_only "$before" || fail=1
echo "review: written to $OUT" >&2
cat "$OUT"
exit $fail
