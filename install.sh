#!/bin/bash
# Run setup profiles in the given order, e.g. ./install.sh base desktop zsh dev
set -euo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/setup"

if [ "$#" -eq 0 ]; then
	echo "Usage: $0 <profile>..."
	echo "Profiles: $(cd "$SETUP_DIR" && ls ./*.sh | sed 's|^\./||; s|\.sh$||' | tr '\n' ' ')"
	exit 1
fi

for profile in "$@"; do
	if [ ! -f "$SETUP_DIR/$profile.sh" ]; then
		echo "error: unknown profile: $profile" >&2
		exit 1
	fi
done

for profile in "$@"; do
	echo "##### $profile #####"
	bash "$SETUP_DIR/$profile.sh"
done
