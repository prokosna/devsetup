#!/bin/bash
# Coding agent CLIs. Run dev.sh first (paseo needs the pnpm-managed Node).
set -euo pipefail

export PNPM_HOME="$HOME/.local/share/pnpm"
export PATH="$PNPM_HOME/nodejs_current/bin:$PNPM_HOME/bin:$PNPM_HOME:$PATH"
command -v npm >/dev/null || {
	echo "error: npm not found; run ./install.sh dev first" >&2
	exit 1
}

echo "##### Claude Code #####"
curl -fsSL https://claude.ai/install.sh | bash

echo "##### Paseo #####"
npm install -g @getpaseo/cli
