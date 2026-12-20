#!/bin/bash
# Link dotfiles and agent config into $HOME. Idempotent.
# Existing targets are moved to ~/.local/state/devsetup/backups/<timestamp>/.
# Usage: ./configure.sh [-n]   (-n: dry run)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BACKUP_DIR="$HOME/.local/state/devsetup/backups/$(date +%Y%m%d%H%M%S)"
DRY_RUN=0
BACKED_UP=0
case "$#:${1:-}" in
0:) ;;
1:-n) DRY_RUN=1 ;;
*)
	echo "Usage: $0 [-n]   (-n: dry run)" >&2
	exit 2
	;;
esac
command -v jq >/dev/null || {
	echo "error: jq is required (./install.sh base)" >&2
	exit 1
}

run() {
	echo "  $*"
	[ "$DRY_RUN" -eq 1 ] || "$@"
}

backup() {
	local dst="$1" rel
	rel="${dst#"$HOME"/}"
	run mkdir -p "$(dirname "$BACKUP_DIR/$rel")"
	run mv "$dst" "$BACKUP_DIR/$rel"
	BACKED_UP=1
}

link() {
	local src="$REPO/$1" dst="$2"
	if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
		return
	fi
	echo "link $dst -> $src"
	if [ -e "$dst" ] || [ -L "$dst" ]; then
		backup "$dst"
	fi
	run mkdir -p "$(dirname "$dst")"
	run ln -s "$src" "$dst"
}

echo "##### Dotfiles #####"
link dotfiles/zsh/zshrc "$HOME/.zshrc"
link dotfiles/git/ignore "$HOME/.config/git/ignore"

if [ ! -f "$HOME/.config/shell/env" ]; then
	echo "copy env.example -> ~/.config/shell/env"
	run mkdir -p "$HOME/.config/shell"
	run cp "$REPO/dotfiles/shell/env.example" "$HOME/.config/shell/env"
fi

# Load the shared env before the interactive guard so non-interactive bash gets it too.
BASHRC="$HOME/.bashrc"
MARKER="# >>> devsetup: load shared env >>>"
if ! grep -qF "$MARKER" "$BASHRC" 2>/dev/null &&
	! grep -qF '.config/shell/env' "$BASHRC" 2>/dev/null; then
	echo "prepend shared env loader to $BASHRC"
	if [ "$DRY_RUN" -eq 0 ]; then
		tmp="$(mktemp)"
		{
			echo "$MARKER"
			echo '[ -f "$HOME/.config/shell/env" ] && . "$HOME/.config/shell/env"'
			echo "# <<< devsetup <<<"
			echo
			[ -f "$BASHRC" ] && cat "$BASHRC"
		} >"$tmp"
		mv "$tmp" "$BASHRC"
	fi
fi

echo "##### Agents #####"
link agents/AGENTS.md "$HOME/.config/agents/AGENTS.md"
link agents/AGENTS.md "$HOME/.gemini/AGENTS.md"
link agents/claude/CLAUDE.md "$HOME/.claude/CLAUDE.md"
for skill in "$REPO"/agents/skills/*/; do
	name="$(basename "$skill")"
	link "agents/skills/$name" "$HOME/.claude/skills/$name"
done

# Merge generic keys into ~/.claude/settings.json (repo wins). Claude Code rewrites
# that file itself, so it is never linked. Arrays are rejected because `*` replaces
# them whole and would wipe locally accumulated entries such as permissions.allow.
BASE="$REPO/agents/claude/settings.base.json"
SETTINGS="$HOME/.claude/settings.json"
if ! jq -e '[.. | arrays] | length == 0' "$BASE" >/dev/null; then
	echo "error: $BASE must not contain arrays" >&2
	exit 1
fi
current='{}'
[ -s "$SETTINGS" ] && current="$(cat "$SETTINGS")"
merged="$(jq -n --argjson cur "$current" --slurpfile base "$BASE" '$cur * $base[0]')"
if [ "$merged" != "$(jq . <<<"$current")" ]; then
	echo "merge settings.base.json -> $SETTINGS"
	if [ "$DRY_RUN" -eq 0 ]; then
		mkdir -p "$(dirname "$SETTINGS")"
		tmp="$(mktemp "$SETTINGS.XXXXXX")"
		printf '%s\n' "$merged" >"$tmp"
		mv "$tmp" "$SETTINGS"
	fi
fi

[ "$DRY_RUN" -eq 0 ] && [ "$BACKED_UP" -eq 1 ] && echo "Backups: $BACKUP_DIR"
echo "Done."
