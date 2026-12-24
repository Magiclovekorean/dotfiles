#!/usr/bin/env bash

set -euo pipefail

# Cd into repo root
cd $(git rev-parse --show-toplevel)

# Build flake for all hosts
for host_dir in hosts/*/; do
    host=${host_dir%/}
    host=${host_dir#hosts/}
    [[ $host == "example" ]] && continue
    echo "Building $host"
    nix build --no-link --print-build-logs ".#nixosConfigurations.$host.config.system.build.toplevel"
done
