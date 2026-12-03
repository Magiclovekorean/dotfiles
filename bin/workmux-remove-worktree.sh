#!/usr/bin/env bash

set -euo pipefail

# Get all workmux worktrees
worktrees=$(workmux list --json 2>/dev/null | jq -r '.[] | "\(.handle)\t\(.path)"')

if [[ -z "$worktrees" ]]; then
    echo "No workmux worktrees found"
    exit 1
fi

# Use fzf to select a worktree
selected=$(echo "$worktrees" | fzf --delimiter=$'\t' --with-nth=1 --prompt="Select worktree to remove: " --height=40% --reverse)

if [[ -z "$selected" ]]; then
    echo "No worktree selected"
    exit 0
fi

name=$(echo "$selected" | cut -f1)
path=$(echo "$selected" | cut -f2)

echo "Removing worktree: $name ($path)"
workmux remove "$name" --keep-branch
