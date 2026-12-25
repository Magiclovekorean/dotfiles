#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT_DIR=$(git rev-parse --show-toplevel)
TMPDIR_TEST=$(mktemp -d)
trap 'rm -rf "$TMPDIR_TEST"' EXIT
export PATH="$TMPDIR_TEST/bin:$PATH"

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

pass() {
    echo "PASS: $*"
}

mkdir -p "$TMPDIR_TEST/bin" "$TMPDIR_TEST/home" "$TMPDIR_TEST/flake"

# nrs: help and missing/empty hostname diagnostics.
output=$(HOME="$TMPDIR_TEST/home" bash "$REPO_ROOT_DIR/bin/nrs" --help)
grep -q "Rebuild and switch NixOS configuration" <<<"$output" ||
    fail "nrs --help did not print usage"

if HOME="$TMPDIR_TEST/home" bash "$REPO_ROOT_DIR/bin/nrs" >"$TMPDIR_TEST/out" 2>&1; then
    fail "nrs accepted a missing ~/.hostname"
fi
grep -q "not found" "$TMPDIR_TEST/out" || fail "nrs missing-hostname diagnostic"

printf '' > "$TMPDIR_TEST/home/.hostname"
if HOME="$TMPDIR_TEST/home" bash "$REPO_ROOT_DIR/bin/nrs" "$TMPDIR_TEST/flake" >"$TMPDIR_TEST/out" 2>&1; then
    fail "nrs accepted an empty hostname"
fi
grep -q "hostname is empty" "$TMPDIR_TEST/out" || fail "nrs empty-hostname diagnostic"

printf 'test-host\n' > "$TMPDIR_TEST/home/.hostname"
mkdir -p "$TMPDIR_TEST/flake"
cat > "$TMPDIR_TEST/bin/sudo" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$NRS_CAPTURE"
EOF
chmod +x "$TMPDIR_TEST/bin/sudo"
export NRS_CAPTURE="$TMPDIR_TEST/nrs.args"
output=$(HOME="$TMPDIR_TEST/home" bash "$REPO_ROOT_DIR/bin/nrs" "$TMPDIR_TEST/flake")
grep -q "Rebuilding host: test-host" <<<"$output" || fail "nrs did not report host"
grep -q "nixos-rebuild switch --flake .*#test-host" "$TMPDIR_TEST/nrs.args" ||
    fail "nrs passed the wrong rebuild arguments"
pass "nrs"

# get-extension-id: slug extraction and missing-input handling.
cat > "$TMPDIR_TEST/bin/curl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$CURL_CAPTURE"
while [[ $# -gt 0 ]]; do
    if [[ "$1" == "-o" ]]; then
        printf 'fake xpi' > "$2"
        exit 0
    fi
    shift
done
EOF
chmod +x "$TMPDIR_TEST/bin/curl"
export CURL_CAPTURE="$TMPDIR_TEST/curl.args"
cat > "$TMPDIR_TEST/bin/unzip" <<'EOF'
#!/usr/bin/env bash
printf '{"gecko":{"id":"test@example.invalid"}}\n'
EOF
chmod +x "$TMPDIR_TEST/bin/unzip"

output=$(bash "$REPO_ROOT_DIR/bin/get-extension-id.sh" https://addons.mozilla.org/en-US/firefox/addon/test-addon/)
[[ "$output" == "test@example.invalid" ]] || fail "get-extension-id URL slug extraction"
grep -q "/latest/test-addon/latest.xpi" "$CURL_CAPTURE" ||
    fail "get-extension-id URL invocation requested the wrong slug"
output=$(bash "$REPO_ROOT_DIR/bin/get-extension-id.sh" plain-addon)
[[ "$output" == "test@example.invalid" ]] || fail "get-extension-id plain slug"
grep -q "/latest/plain-addon/latest.xpi" "$CURL_CAPTURE" ||
    fail "get-extension-id plain-slug invocation requested the wrong slug"

if bash "$REPO_ROOT_DIR/bin/get-extension-id.sh" >"$TMPDIR_TEST/out" 2>&1; then
    fail "get-extension-id accepted missing input"
fi
grep -q "Usage:" "$TMPDIR_TEST/out" || fail "get-extension-id usage diagnostic"
pass "get-extension-id"

# claude-statusline: invalid input and missing credentials.
output=$(env -u ANTHROPIC_AUTH_TOKEN -u ANTHROPIC_API_KEY \
    bash -c 'printf "{bad" | node "$1"' _ "$REPO_ROOT_DIR/bin/claude-statusline")
grep -q "Set ANTHROPIC" <<<"$output" || fail "claude-statusline missing-key diagnostic"
output=$(ANTHROPIC_AUTH_TOKEN=test bash -c 'printf "{}" | node "$1"' _ "$REPO_ROOT_DIR/bin/claude-statusline")
grep -q "Invalid statusline input" <<<"$output" || fail "claude-statusline invalid-input diagnostic"

pass "claude-statusline"

# FFmpeg wrappers: default output names and CRF forwarding.
cat > "$TMPDIR_TEST/bin/ffmpeg" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$FFMPEG_CAPTURE"
EOF
chmod +x "$TMPDIR_TEST/bin/ffmpeg"
export FFMPEG_CAPTURE="$TMPDIR_TEST/ffmpeg.args"

bash "$REPO_ROOT_DIR/bin/resolve-export" "sample.mov"
grep -q -- "-crf 18" "$TMPDIR_TEST/ffmpeg.args" || fail "resolve-export default CRF"
grep -q "sample-h264.mp4" "$TMPDIR_TEST/ffmpeg.args" || fail "resolve-export default filename"

bash "$REPO_ROOT_DIR/bin/resolve-export" "sample.mov" "custom.mp4" "24"
grep -q -- "-crf 24" "$TMPDIR_TEST/ffmpeg.args" || fail "resolve-export custom CRF"

bash "$REPO_ROOT_DIR/bin/resolve-import" "sample.mov"
grep -q "sample-resolve.mov" "$TMPDIR_TEST/ffmpeg.args" || fail "resolve-import default filename"
grep -q "dnxhr_hq" "$TMPDIR_TEST/ffmpeg.args" || fail "resolve-import codec settings"

if bash "$REPO_ROOT_DIR/bin/resolve-export" >"$TMPDIR_TEST/out" 2>&1; then
    fail "resolve-export accepted missing input"
fi
grep -q "usage:" "$TMPDIR_TEST/out" || fail "resolve-export usage diagnostic"
pass "media conversion wrappers"

# workmux remove: cancellation exits cleanly.
cat > "$TMPDIR_TEST/bin/workmux" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$WORKMUX_CAPTURE"
if [[ "${1:-}" == "remove" ]]; then
    echo "workmux remove must not be called after cancellation" >&2
    exit 1
fi
printf '[{"handle":"feature","path":"/tmp/feature"}]\n'
EOF
chmod +x "$TMPDIR_TEST/bin/workmux"
cat > "$TMPDIR_TEST/bin/jq" <<'EOF'
#!/usr/bin/env bash
printf 'feature\t/tmp/feature\n'
EOF
chmod +x "$TMPDIR_TEST/bin/jq"
cat > "$TMPDIR_TEST/bin/fzf" <<'EOF'
#!/usr/bin/env bash
exit 130
EOF
chmod +x "$TMPDIR_TEST/bin/fzf"
export WORKMUX_CAPTURE="$TMPDIR_TEST/workmux.args"

bash "$REPO_ROOT_DIR/bin/workmux-remove-worktree.sh"
grep -q '^list' "$WORKMUX_CAPTURE" ||
    fail "workmux-remove-worktree did not list worktrees"
if grep -q 'remove' "$WORKMUX_CAPTURE"; then
    fail "workmux-remove-worktree called remove after cancellation"
fi
pass "workmux-remove-worktree cancellation"
