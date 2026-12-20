# Shared helpers for agy-coworker scripts. Source, don't execute.
# agy exits 0 on several kinds of incomplete runs, so success is judged from the log.

AGY_TIMEOUT=${AGY_TIMEOUT:-30m}

require_agy_and_repo() {
	command -v agy >/dev/null 2>&1 || { echo "agy is not on PATH" >&2; exit 1; }
	ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "not inside a git repository" >&2; exit 1; }
	cd "$ROOT" || exit 1
}

# Tracked content plus contents of untracked files that existed beforehand.
# Call snapshot_tree first; it records the untracked list used here.
snapshot_tree() { untracked_before=$(git ls-files --others --exclude-standard); }
fingerprint() {
	git status --porcelain --untracked-files=no
	git diff HEAD --binary
	printf '%s\n' "$untracked_before" | grep -v '^$' | git hash-object --stdin-paths 2>/dev/null
}
new_untracked_files() {
	comm -13 <(printf '%s\n' "$untracked_before" | sort) <(git ls-files --others --exclude-standard | sort) | grep -v '^$'
}

# Runs agy, writing combined output to $1; remaining args are passed to agy.
run_agy() {
	local log=$1; shift
	# Agents often run code to verify claims; keep that from littering the tree.
	PYTHONDONTWRITEBYTECODE=1 agy --print-timeout="$AGY_TIMEOUT" "$@" >"$log" 2>&1
}

# Prints reasons the run is incomplete; returns 1 if any.
check_agy_log() {
	local log=$1 status=$2 fail=0
	if grep -qE 'timeout waiting for response|print timeout after' "$log"; then
		echo "FAILED: agy hit --print-timeout ($AGY_TIMEOUT); output is incomplete. Raise AGY_TIMEOUT and rerun." >&2; fail=1
	fi
	if grep -qE 'terminating .* background task' "$log"; then
		echo "FAILED: agy was cut off while a background task was running; output is incomplete." >&2; fail=1
	fi
	if [ "$(wc -l <"$log")" -lt 5 ] && grep -qiE 'quota|rate limit|resource.?exhausted' "$log"; then
		echo "FAILED: looks like a quota / rate-limit error." >&2; fail=1
	fi
	[ "$status" -ne 0 ] && { echo "FAILED: agy exited $status." >&2; fail=1; }
	[ ! -s "$log" ] && { echo "FAILED: agy produced no output." >&2; fail=1; }
	return $fail
}

# Read-only runs: fail if the agent touched tracked/pre-existing files, warn on new files.
check_read_only() {
	local before=$1 fail=0 extra
	if [ "$(fingerprint)" != "$before" ]; then
		echo "FAILED: tracked or pre-existing files changed during a read-only run. Inspect git status/diff." >&2; fail=1
	fi
	extra=$(new_untracked_files)
	if [ -n "$extra" ]; then
		echo "WARNING: new untracked files appeared (likely from the agent running code); review and remove if unwanted:" >&2
		printf '  %s\n' $extra >&2
	fi
	return $fail
}
