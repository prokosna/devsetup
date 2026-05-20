#!/bin/bash
set -euo pipefail

echo "##### Setup zsh #####"
sudo apt update
sudo apt install -y \
	zsh \
	fonts-powerline

sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

git clone https://github.com/zsh-users/zsh-autosuggestions ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions
git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting

echo "##### Install .zshrc #####"
if [ -f "$HOME/.zshrc" ]; then
	BACKUP="$HOME/.zshrc.bak.$(date +%Y%m%d%H%M%S)"
	echo "  Existing .zshrc found; backing up to $BACKUP"
	mv "$HOME/.zshrc" "$BACKUP"
fi
cp zshrc ~/.zshrc

echo "##### Change default shell to zsh #####"
ZSH_PATH="$(command -v zsh)"
sudo chsh -s "$ZSH_PATH" "$USER"
echo "Default shell changed to $ZSH_PATH. Re-login (or open a new WSL session) for it to take effect."
