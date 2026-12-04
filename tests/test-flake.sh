#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

echo "Running check-flake.sh"
bash "$SCRIPT_DIR/test-flake/check-flake.sh"

echo "Running build-flake.sh"
bash "$SCRIPT_DIR/test-flake/build-flake.sh"
