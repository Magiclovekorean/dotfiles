#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT_DIR=$(git rev-parse --show-toplevel)

echo "Running test-dotfiles.sh"
bash "$REPO_ROOT_DIR/tests/test-dotfiles.sh"

echo "Running test-bin.sh"
bash "$REPO_ROOT_DIR/tests/test-bin.sh"

echo "Running check-flake.sh"
bash "$REPO_ROOT_DIR/tests/test-flake/check-flake.sh"

echo "Running build-flake.sh"
bash "$REPO_ROOT_DIR/tests/test-flake/build-flake.sh"
