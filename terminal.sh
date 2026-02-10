#!/bin/bash

echo "##### Install pkg-config #####"
sudo apt update
sudo apt install -y pkg-config libfontconfig1-dev

echo "##### Install alacritty #####"
cargo install --locked alacritty

echo "##### Install zellij #####"
cargo install --locked zellij

echo "##### Set alacritty as default terminal #####"
sudo update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator ~/.cargo/bin/alacritty 50
