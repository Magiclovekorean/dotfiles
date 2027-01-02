#!/usr/bin/env bash

set -euo pipefail

cd $(git rev-parse --show-toplevel)

for host in hosts/*/; do
    host=${host%/}
    host=${host#hosts/}
    [[ $host == "example" ]] && continue
    echo "Building $host"
    nix build --no-link --print-build-logs ".#nixosConfigurations.$host.config.system.build.toplevel"
done
