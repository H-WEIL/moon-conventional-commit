#!/usr/bin/env bash
# Run from the project root after moon build --target native.
set -euo pipefail
file=$(mktemp "./hook message.XXXXXXXX")
trap 'rm -f -- "$file"' EXIT

check_hook() {
  local label=$1 expected=$2 fragment=$3 output status=0
  shift 3
  output=$(bash examples/git-hooks/commit-msg "$@" 2>&1 >/dev/null) || status=$?
  printf '%s (exit %s)\n%s\n' "$label" "$status" "$output"
  [[ $status == "$expected" && $output == *"$fragment"* ]]
}

check_hook 'no argument' 2 'missing message file'
check_hook 'missing path' 2 'cannot read' "$file.missing"
check_hook 'empty file' 0 '' "$file"
printf '# comment only\n' > "$file"
check_hook 'comments only' 0 '' "$file"
printf 'fix:no space\n\n# template\nBody\n\nRefs: #7\n' > "$file"
check_hook 'invalid message' 1 'line 1, column 4' "$file"
printf 'fix: add space\r\n\r\n# template\r\nBody\r\n\r\nRefs: #7\r\n' > "$file"
check_hook 'valid multiline CRLF' 0 '' "$file"
printf '%s\n' '--help' > "$file"
check_hook 'option-like title' 1 'line 1, column 7' "$file"
echo 'PASS: commit-msg hook'
