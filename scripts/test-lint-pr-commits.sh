#!/usr/bin/env bash
# Run from the project root after moon build --target native.
set -euo pipefail
root=$PWD
check=$root/scripts/lint-pr-commits.sh
cli=$root/_build/native/debug/build/cmd/main/main
semver=$root/_build/native/debug/build/examples/semver/cmd/main/main
if [[ -f $cli.exe ]]; then
  cli=$cli.exe
  semver=$semver.exe
fi
[[ -x $cli && -x $semver ]]

replay() {
  local label=$1 base=$2 head=$3 expected_status=$4 summary=$5
  local status=0
  output=$(BASE_SHA="$base" HEAD_SHA="$head" bash "$check" 2>&1) || status=$?
  printf '%s (exit %s)\n%s\n' "$label" "$status" "$output"
  [[ $status == "$expected_status" && $output == *"$summary"* ]]
}

history_replay() {
  local label=$1 merge=$2 expected_count=$3 base head sha
  if ! base=$(git rev-parse --verify "$merge^1") ||
    ! head=$(git rev-parse --verify "$merge^2"); then
    printf 'SKIP: %s history is unavailable\n' "$label"
    return 0
  fi
  replay "$label" "$base" "$head" 0 "checked=$expected_count passed=$expected_count invalid=0 errors=0"
  for sha in $(git rev-list --no-merges "$base..$head"); do
    [[ $output == *"pass: $sha"* ]]
  done
}

history_replay 'B1 PR #1' 71ed02b 4
history_replay 'B2 PR #2' 7b92a55 2

temp_root=$(cd "${TMPDIR:-/tmp}" && pwd -P)
fixture=$(mktemp -d "$temp_root/commit-lint.XXXXXXXX")
cleanup() {
  cd "$root"
  if [[ $fixture == "$temp_root"/commit-lint.* && -d $fixture &&
    $(cd "$fixture" && pwd -P) == "$fixture" ]]; then
    rm -rf -- "$fixture"
  fi
}
trap cleanup EXIT
cd "$fixture"
git init -q -b main
git config user.name 'Local Replay'
git config user.email 'local-replay@example.invalid'
git config commit.gpgsign false
git config core.hooksPath "$fixture/no-hooks"
git config gc.auto 0

commit() {
  git commit -q --allow-empty --cleanup=verbatim -m "$1"
  git rev-parse HEAD
}

initial=$(commit 'chore: initialize fixture')
bad1=$(commit 'fix:no space')
good=$(commit 'docs: explain usage')
bad2=$(commit 'feat(api: add endpoint')
native=./_build/native/debug/build
mkdir -p "$native/cmd/main" "$native/examples/semver/cmd/main"
cp "$cli" "$native/cmd/main/"
cp "$semver" "$native/examples/semver/cmd/main/"

replay 'B3 continue after first violation' "$initial" "$bad2" 1 'checked=3 passed=1 invalid=2 errors=0'
[[ $output == *"invalid: $bad1"* && $output == *"pass: $good"* && $output == *"invalid: $bad2"* ]]

git switch -q -c side
side=$(commit 'feat: add side change')
git switch -q main
main=$(commit 'docs: update main')
git merge -q --no-ff -m 'This merge title is intentionally invalid' side
merge=$(git rev-parse HEAD)
replay 'B4 skip a true merge commit' "$bad2" "$merge" 0 'checked=2 passed=2 invalid=0 errors=0'
[[ $output == *"pass: $side"* && $output == *"pass: $main"* && $output != *"$merge"* ]]

full_message=$'feat: add full message\n\n正文包含 "引号" 与 \\ 路径\n\nBREAKING CHANGE: drop old entrypoint'
full=$(commit "$full_message")
original=$(basename "$cli")
cp "$cli" "$native/cmd/main/real-$original"
rm -- "$native/cmd/main/$original"
cat > "$native/cmd/main/main" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
printf '%s' "$MOON_CC_MESSAGE" > received.txt
if [[ -n ${REPLAY_FAIL_MESSAGE:-} && $MOON_CC_MESSAGE == "$REPLAY_FAIL_MESSAGE" ]]; then
  exit 9
fi
exec "$(dirname "$0")/real-$REPLAY_CLI_NAME" "$@"
WRAPPER
chmod +x "$native/cmd/main/main"
export REPLAY_CLI_NAME=$original
replay 'B5 pass title, body and footer as one message' "$merge" "$full" 0 'checked=1 passed=1 invalid=0 errors=0'
printf '%s' "$full_message" > expected.txt
cmp expected.txt received.txt
printf 'B5 complete input matches byte-for-byte\n'
REPLAY_FAIL_MESSAGE='docs: explain usage' \
  replay 'B7 CLI runtime error takes priority over violations' "$initial" "$bad2" 2 \
    'checked=3 passed=0 invalid=2 errors=1'
[[ $output == *"error: $good CLI exit 9"* ]]
rm -- "$native/cmd/main/main"

replay 'B6 equal endpoints' "$full" "$full" 0 'checked=0 passed=0 invalid=0 errors=0'
tree=$(git rev-parse "$full^{tree}")
merge_only=$(git commit-tree "$tree" -p "$full" -p "$side" -m 'Only a merge')
replay 'B6 merge-only range' "$full" "$merge_only" 0 'checked=0 passed=0 invalid=0 errors=0'

replay 'B7 missing endpoint' '' "$full" 2 'BASE_SHA must be a full commit SHA'
replay 'B7 missing object' "$(printf '%040d' 0)" "$full" 2 'does not identify an available commit'
replay 'B7 missing CLI with SemVer present' "$merge" "$full" 2 'missing executable'
cp "$cli" "$native/cmd/main/"

export REPLAY_REAL_GIT
REPLAY_REAL_GIT=$(command -v git)
mkdir shim
cat > shim/git <<'WRAPPER'
#!/usr/bin/env bash
if [[ $1 == "$REPLAY_FAIL_COMMAND" ]]; then
  exit 128
fi
exec "$REPLAY_REAL_GIT" "$@"
WRAPPER
chmod +x shim/git
PATH="$fixture/shim:$PATH" REPLAY_FAIL_COMMAND=rev-list \
  replay 'B7 failed range enumeration' "$merge" "$full" 2 'cannot enumerate PR commits'
PATH="$fixture/shim:$PATH" REPLAY_FAIL_COMMAND=log \
  replay 'B7 failed message read' "$merge" "$full" 2 'cannot read commit message'
[[ $output == *'checked=1 passed=0 invalid=0 errors=1'* ]]

option=$(commit '--help')
replay 'B8 option-like title and two native executables' "$full" "$option" 1 'checked=1 passed=0 invalid=1 errors=0'
[[ $output == *"invalid: $option"* ]]
git log --all --graph --format='%h %p'
