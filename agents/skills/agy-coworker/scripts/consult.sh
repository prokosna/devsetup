#!/usr/bin/env bash
# Read-only consultation: second opinion on a plan/design, or an investigation question. agy plan mode.
set -uo pipefail
. "$(dirname "$0")/lib.sh"

MODEL=${AGY_CONSULT_MODEL:-gemini-4-neon-medium}
OUT=""
usage() {
	cat >&2 <<USAGE
usage: consult.sh [-o <out-file>] [-m <model>] <prompt-file>
  -m  model (default $MODEL; env AGY_CONSULT_MODEL). gemini-4-neon-high for hard design questions,
      gemini-4-neon-low for cheap lookups ("where is X used?").
  env AGY_TIMEOUT (default $AGY_TIMEOUT)
USAGE
	exit 2
}
while getopts "o:m:h" opt; do
	case $opt in o) OUT=$OPTARG ;; m) MODEL=$OPTARG ;; *) usage ;; esac
done
shift $((OPTIND - 1))
[ $# -eq 1 ] || usage
PROMPT=$(realpath "$1")
[ -n "$OUT" ] && OUT=$(realpath -m "$OUT")
[ -f "$PROMPT" ] || { echo "$PROMPT: prompt file not found" >&2; exit 1; }
require_agy_and_repo

WORK=$(mktemp -d "${TMPDIR:-/tmp}/agy-consult.XXXXXX")
LOG="$WORK/agy.log"
[ -z "$OUT" ] && OUT="$WORK/answer.md"
snapshot_tree
before=$(fingerprint)

echo "consult: model=$MODEL timeout=$AGY_TIMEOUT workdir=$WORK" >&2
run_agy "$LOG" --model "$MODEL" --mode plan --add-dir "$ROOT" --add-dir "$(dirname "$PROMPT")" \
	--print="$(printf 'You are a consulted peer. Do NOT modify any files; read the repository at %s as needed.\n\n' "$ROOT"; cat "$PROMPT")"
status=$?
[ "$OUT" != "$LOG" ] && cp "$LOG" "$OUT"
fail=0
check_agy_log "$LOG" "$status" || fail=1
check_read_only "$before" || fail=1
echo "consult: written to $OUT" >&2
cat "$OUT"
exit $fail
