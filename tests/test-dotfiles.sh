#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT_DIR=$(git rev-parse --show-toplevel)
cd "$REPO_ROOT_DIR"

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

pass() {
    echo "PASS: $*"
}

# Syntax-check every repository script and shell fragment.
while IFS= read -r -d '' file; do
    bash -n "$file" || fail "bash syntax: $file"
done < <(find . -path './.git' -prune -o -type f -name '*.sh' -print0)

for file in bin/*; do
    [[ -f "$file" ]] || continue
    if head -n 1 "$file" | grep -qE '^#!.*(ba)?sh'; then
        bash -n "$file" || fail "bash syntax: $file"
    fi
done
pass "shell syntax"

if command -v shellcheck >/dev/null 2>&1; then
    while IFS= read -r -d '' file; do
        shellcheck --severity=error "$file" || fail "ShellCheck: $file"
    done < <(find . -path './.git' -prune -o -type f -name '*.sh' -print0)
    for file in bin/*; do
        [[ -f "$file" ]] || continue
        if head -n 1 "$file" | grep -qE '^#!.*(ba)?sh'; then
            shellcheck --severity=error "$file" || fail "ShellCheck: $file"
        fi
    done
    pass "ShellCheck error-level diagnostics"
fi

if command -v alejandra >/dev/null 2>&1; then
    alejandra --check flake.nix configuration.nix home.nix hosts
    pass "Alejandra formatting"
fi

if command -v stylua >/dev/null 2>&1; then
    stylua --check home/config/nvim home/config/hypr
    pass "StyLua formatting"
fi

# Host identity and metadata invariants.
for host_dir in hosts/*/; do
    host_dir=${host_dir%/}
    host=${host_dir#hosts/}
    [[ "$host" == "example" ]] && continue

    for file in username git-name git-email configuration.nix; do
        [[ -f "$host_dir/$file" ]] || fail "$host is missing $file"
    done

    username=$(tr -d '[:space:]' < "$host_dir/username")
    git_name=$(tr -d '\r\n' < "$host_dir/git-name")
    git_email=$(tr -d '[:space:]' < "$host_dir/git-email")
    [[ -n "$username" && "$username" != "<USERNAME>" && "$username" != changeme ]] ||
        fail "$host has an invalid username"
    [[ -n "$git_name" && "$git_name" != "<GITNAME>" ]] ||
        fail "$host has an invalid git name"
    [[ -n "$git_email" && "$git_email" != "<GITEMAIL>" ]] ||
        fail "$host has an invalid git email"

    grep -Fq "networking.hostName = \"$host\";" "$host_dir/configuration.nix" ||
        fail "$host configuration has no matching hostname"
done
pass "host metadata and hostnames"

# Ensure executable scripts stay executable.
while IFS= read -r -d '' file; do
    [[ -x "$file" ]] || fail "$file is not executable"
done < <(find bin -maxdepth 1 -type f -print0)
pass "bin executable modes"

# Secret files must remain ignored and untracked.
for file in \
    home/config/anki/sync-username \
    home/config/anki/sync-key \
    home/config/opencode/service.json \
    home/config/opencode/config.toml \
    home/config/opencode/opencode.json \
    home/config/opencode/tui.json; do
    git check-ignore -q "$file" || fail "$file is not gitignored"
    if git ls-files --error-unmatch "$file" >/dev/null 2>&1; then
        fail "$file is tracked"
    fi
done
pass "secret and runtime files"

# Dotfile directory mappings and prompt directories must be present.
[[ -d home/config ]] || fail "home/config is missing"
[[ -d home/claude/agents ]] || fail "Claude agents directory is missing"
[[ -d home/claude/commands ]] || fail "Claude commands directory is missing"
for sub in agents commands; do
    while IFS= read -r -d '' file; do
        [[ -f "$file" ]] || fail "missing Claude $sub prompt: $file"
    done < <(find "home/claude/$sub" -maxdepth 1 -type f -print0)
done
pass "dotfile directories and prompt mappings"
