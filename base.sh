#!/bin/bash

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
cat > "$HOME/.config/shell/env" <<'EOF'
# Shared environment variables for bash and zsh.
# Sourced from .bashrc (before the interactive guard) and .zshrc,
# so both interactive and non-interactive shells get the same PATH.
# Must stay POSIX sh compatible.

# Idempotent PATH helpers (so re-sourcing never duplicates entries)
_path_prepend() { case ":$PATH:" in *":$1:"*) ;; *) PATH="$1:$PATH";; esac; }
_path_append()  { case ":$PATH:" in *":$1:"*) ;; *) PATH="$PATH:$1";; esac; }

### Custom environment values here ###
# Please use _path_prepend or _path_append to register new environment values.
# It is recommended to use -f check for shell script execution.
# Example:
# _path_prepend "$HOME/.local/share/pnpm"
# [ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
################################

export PATH
unset -f _path_prepend _path_append
EOF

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

echo "##### Prohibit global pip install #####"
echo "$export PIP_REQUIRE_VIRTUALENV=true" >> ~/.bashrc
