#!/bin/bash
# Language toolchains. PATH setup lives in ~/.config/shell/env, not in rc files.
set -euo pipefail

echo "##### Python (uv) #####"
curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh

echo "##### Node.js (pnpm) #####"
export PNPM_HOME="$HOME/.local/share/pnpm"
export PATH="$PNPM_HOME/bin:$PNPM_HOME:$PATH"
if ! command -v pnpm >/dev/null; then
	# The installer appends PNPM_HOME to the rc file of $SHELL; point it at bash so
	# the tracked zshrc stays clean (~/.config/shell/env already sets PNPM_HOME).
	curl -fsSL https://get.pnpm.io/install.sh | env SHELL="$(command -v bash)" sh -
fi
pnpm env use --global lts

echo "##### Rust #####"
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path
