#!/usr/bin/env bash

set -euo pipefail

# Get all workmux worktrees (preserve stderr for diagnostics)
worktrees=$(workmux list --json 2>&1)
workmux_exit=$?

if [[ $workmux_exit -ne 0 ]]; then
    echo "Error running 'workmux list':" >&2
    echo "$worktrees" >&2
    exit 1
fi

worktrees=$(echo "$worktrees" | jq -r '.[] | "\(.handle)\t\(.path)"')

if [[ -z "$worktrees" ]]; then
    echo "No workmux worktrees found"
    exit 1
fi

# Use fzf to select a worktree (handle cancellation explicitly)
selected=$(echo "$worktrees" | fzf --delimiter=$'\t' --with-nth=1 --prompt="Select worktree to remove: " --height=40% --reverse)
fzf_exit=$?

if [[ $fzf_exit -eq 130 ]] || [[ $fzf_exit -eq 1 ]]; then
    # 130 = Esc/Ctrl-C (cancel), 1 = no match
    exit 0
elif [[ $fzf_exit -ne 0 ]]; then
    # Other fzf errors
    echo "fzf error (exit code: $fzf_exit)" >&2
    exit 1
fi

if [[ -z "$selected" ]]; then
    echo "No worktree selected"
    exit 0
fi

name=$(echo "$selected" | cut -f1)
path=$(echo "$selected" | cut -f2)

echo "Removing worktree: $name ($path)"
workmux remove "$name" --keep-branch
