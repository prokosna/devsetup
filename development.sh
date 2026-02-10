#!/bin/bash

echo "##### Python (uv) #####"
curl -LsSf https://astral.sh/uv/install.sh | sh

echo "##### Node.js (pnpm) #####"
curl -fsSL https://get.pnpm.io/install.sh | sh -

echo "##### Rust #####"
curl https://sh.rustup.rs -sSf | sh
