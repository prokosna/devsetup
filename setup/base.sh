#!/bin/bash
# Headless CLI and build essentials.
set -euo pipefail

sudo apt-get update
sudo apt-get install -y \
	git \
	git-lfs \
	gh \
	vim \
	curl \
	wget \
	unzip \
	jq \
	ripgrep \
	tree \
	htop \
	screen \
	build-essential \
	clang \
	cmake \
	pkg-config \
	cifs-utils
