#!/bin/bash
# zsh + oh-my-zsh with plugins. Link ~/.zshrc afterwards with ./configure.sh.
set -euo pipefail

sudo apt-get update
sudo apt-get install -y zsh fonts-powerline

if [ ! -d "$HOME/.oh-my-zsh" ]; then
	# KEEP_ZSHRC: configure.sh owns ~/.zshrc.
	KEEP_ZSHRC=yes RUNZSH=no CHSH=no sh -c \
		"$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

PLUGINS="$HOME/.oh-my-zsh/custom/plugins"
for repo in zsh-users/zsh-autosuggestions zsh-users/zsh-syntax-highlighting; do
	dir="$PLUGINS/${repo#*/}"
	if [ -d "$dir" ]; then
		git -C "$dir" pull --ff-only
	else
		git clone "https://github.com/$repo.git" "$dir"
	fi
done

ZSH_PATH="$(command -v zsh)"
if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$ZSH_PATH" ]; then
	sudo chsh -s "$ZSH_PATH" "$USER"
	echo "Default shell changed to $ZSH_PATH. Re-login for it to take effect."
fi
