#!/bin/bash
# Desktop-only packages (GUI, input method).
set -euo pipefail

sudo apt-get update
sudo apt-get install -y \
	vim-gtk3 \
	fcitx5-mozc

sudo update-alternatives --set editor "$(command -v vim.gtk3)"
