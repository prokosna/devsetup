#!/bin/bash

set -e

ROOT_DIR="$(cd "$(dirname "$0")/../.." || exit; pwd -P)"
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "${SCRIPT_DIR}/consts.sh"

docker run -itd \
	--name $CONTAINER_NAME \
	-v $ROOT_DIR:/workspace \
	-v $HOME/.gitconfig:/home/$USER/.gitconfig:ro \
	-v $HOME/.ssh:/home/$USER/.ssh \
	-v $HOME/.config/git:/home/$USER/.config/git \
	-v $HOME/.docker:/home/$USER/.docker \
	-v $HOME/.local/share/pnpm:/home/$USER/.local/share/pnpm \
	-v $HOME/.cache:/home/$USER/.cache \
	-v /etc/localtime:/etc/localtime:ro \
	-v /var/run/docker.sock:/var/run/docker.sock \
	--network host \
	--hostname dev_docker \
	--add-host "host.docker.internal:host-gateway" \
	$IMAGE_NAME
