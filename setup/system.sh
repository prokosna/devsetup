#!/bin/bash
# System inspection and network tools.
set -euo pipefail

sudo apt-get update
sudo apt-get install -y \
	lm-sensors \
	stress-ng \
	sysstat \
	iperf3 \
	nmap \
	net-tools \
	strace \
	cpu-checker \
	btop
