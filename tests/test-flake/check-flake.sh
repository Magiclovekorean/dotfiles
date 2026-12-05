#!/usr/bin/env bash

set -euo pipefail

cd $(git rev-parse --show-toplevel)
nix flake check --print-build-logs