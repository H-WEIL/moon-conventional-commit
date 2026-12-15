#!/usr/bin/env bash
# Run in the Git repository to check. BASE_SHA and HEAD_SHA are full commit IDs.
set -euo pipefail

fail() {
  printf '%s\n' "$1" >&2
  exit 2
}

for field in BASE_SHA HEAD_SHA; do
  sha=${!field:-}
  if [[ ! $sha =~ ^([0-9a-fA-F]{40}|[0-9a-fA-F]{64})$ ]]; then
    fail "$field must be a full commit SHA"
  fi
  if ! kind=$(git cat-file -t "$sha") || [[ $kind != commit ]]; then
    fail "$field does not identify an available commit: $sha"
  fi
done

if ! commits=$(git rev-list --reverse --no-merges "$BASE_SHA..$HEAD_SHA"); then
  fail "cannot enumerate PR commits"
fi

checked=0
passed=0
invalid=0
errors=0

if [[ -n $commits ]]; then
  cli=./_build/native/debug/build/cmd/main/main
  if [[ ! -x $cli && -x $cli.exe ]]; then
    cli=$cli.exe
  fi
  [[ -x $cli ]] || fail "missing executable: $cli"

  while IFS= read -r sha; do
    checked=$((checked + 1))
    if ! message=$(git log -1 --format=%B "$sha"); then
      printf 'error: %s cannot read commit message\n' "$sha" >&2
      errors=$((errors + 1))
      continue
    fi
    # --from-env keeps even messages starting with "--" in the input data.
    if diagnostic=$(MOON_CC_MESSAGE="$message" "$cli" lint --from-env 2>&1); then
      printf 'pass: %s\n' "$sha"
      passed=$((passed + 1))
    else
      status=$?
      if [[ $status == 1 ]]; then
        printf 'invalid: %s\n' "$sha" >&2
        invalid=$((invalid + 1))
      else
        printf 'error: %s CLI exit %s\n' "$sha" "$status" >&2
        errors=$((errors + 1))
      fi
      # Limit each diagnostic to its first line and quote shell metacharacters.
      printf '  diagnostic: %q\n' "${diagnostic%%$'\n'*}" >&2
    fi
  done <<< "$commits"
fi

printf 'checked=%s passed=%s invalid=%s errors=%s\n' "$checked" "$passed" "$invalid" "$errors"
if (( errors > 0 )); then
  exit 2
fi
if (( invalid > 0 )); then
  exit 1
fi
