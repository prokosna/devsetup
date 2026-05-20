#!/bin/bash
set -euo pipefail

echo "##### Install base packages #####"
sudo apt update
sudo apt upgrade -y
sudo apt install -y \
	git \
	git-lfs \
	vim-gtk3 \
	curl \
	wget \
	htop \
	screen \
	fcitx5-mozc \
	clang \
	cmake \
	cifs-utils \
	tree

echo "##### Setup vim #####"
VIM_GTK3_PATH=$(which vim.gtk3)
sudo update-alternatives --set editor "$VIM_GTK3_PATH"

echo "##### Setup .config/shell/env #####"
mkdir -p "$HOME/.config/shell"
if [ ! -f "$HOME/.config/shell/env" ]; then
	cat > "$HOME/.config/shell/env" <<'EOF'
# Shared environment variables for bash and zsh.
# Sourced from .bashrc (before the interactive guard) and .zshrc,
# so both interactive and non-interactive shells get the same PATH.
# Must stay POSIX sh compatible.

### Custom environment values here ###
# Use `-f` check before sourcing tool-managed env files.
# Examples:
# export PNPM_HOME="$HOME/.local/share/pnpm"
# export PATH="$PNPM_HOME:$PATH"
# [ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
################################
EOF
else
	echo "  $HOME/.config/shell/env already exists; leaving it untouched."
fi

echo "##### Prepend shared env loader to .bashrc #####"
BASHRC="$HOME/.bashrc"
MARKER="# >>> Custom (added): load shared env BEFORE the interactive guard >>>"
touch "$BASHRC"
if ! grep -qF "$MARKER" "$BASHRC"; then
	TMP_BASHRC=$(mktemp)
	cat > "$TMP_BASHRC" <<'EOF'
# >>> Custom (added): load shared env BEFORE the interactive guard >>>
[ -f "$HOME/.config/shell/env" ] && . "$HOME/.config/shell/env"
# <<< Custom (added) <<<

EOF
	cat "$BASHRC" >> "$TMP_BASHRC"
	mv "$TMP_BASHRC" "$BASHRC"
fi
