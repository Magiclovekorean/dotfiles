#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT_DIR=$(git rev-parse --show-toplevel)

echo "Running check-flake.sh"
bash "$REPO_ROOT_DIR/tests/test-flake/check-flake.sh"

echo "Running build-flake.sh"
bash "$REPO_ROOT_DIR/tests/test-flake/build-flake.sh"
