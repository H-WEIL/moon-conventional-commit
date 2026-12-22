# Changelog

All notable changes to this project are documented in this file.

The format is based on Keep a Changelog, and this project adheres to Semantic Versioning.

## [0.1.1] - 2026-12-22

### Fixed

- Report a misplaced `!` at its original column and offset when a header starts with whitespace ([#6](https://github.com/H-WEIL/moon-conventional-commit/issues/6)).
- Return exit code 2 when the sample commit-msg hook cannot read the message file. Keep empty and comment-only files distinct from read errors, and pass option-like messages as data ([#7](https://github.com/H-WEIL/moon-conventional-commit/issues/7)).

### Added

- Run native CLI and hook checks in CI, including comparisons of text and JSON diagnostic coordinates.
- Document the design references and their licenses alongside attribution for the specification examples.

## [0.1.0] - 2026-12-19

### Added

- CLI tool with `parse`, `lint`, `format`, `--help`, `--version` subcommands
- JSON output mode for `parse` command (`--json`)
- Structured failure JSON on stderr for `parse --json`, with exit 1 and the existing success object preserved on stdout
- PR commit-message workflow and local replay for the full messages of non-merge commits
- Environment-variable input mode (`--from-env` with `MOON_CC_MESSAGE`)
- CLI exit codes: 0 success, 1 invalid message, 2 argument/runtime error
- Convenience APIs: `is_valid`, `footers_of`, `breaking_description`
- Git commit-msg hook example
- GitHub Actions commit-lint example
- Semantic version bump recommendation example
- Third-party library usage example
- `demo` subcommand providing a self-contained, one-command runnable prototype
- Executable example entrypoints (`examples/library-usage`, `examples/semver/cmd/main`) runnable with `moon run`
- CI step that actually runs `demo` and both example entrypoints
- Expanded the test suite to 105 tests per target (wasm, wasm-gc, js and native), all passing in both debug and release builds.

### Fixed

- Omitting the message after `parse --json` now returns an argument error (exit 2). An explicit empty message still returns `EmptyMessage` (exit 1).
- `--from-env` passes the environment value directly to the parser, including messages that begin with `--`.

- Body text containing `: ` no longer misclassified as footer when token has spaces
- Footer token validation now follows spec rule 9 (hyphen for whitespace, BREAKING CHANGE exception)
- Footer continuation lines work without indentation
- Text after a blank line following a footer is now retained in the footer value instead of
  being dropped (spec rule 10); continuation indentation is preserved
- `BREAKING CHANGE #...` is no longer treated as a breaking footer: spec rule 12 requires the
  colon-and-space form. Empty-value footers such as `Refs #` are kept as body text, consistent
  with `Refs: `
- JSON escaping now covers `\b`, `\f` and U+0000–U+001F control characters
- `UnclosedScope` diagnostic now includes actual fragment
- `feat:x` (no space after colon) now rejected per spec
- `feat!(api): x` (misplaced breaking marker) now rejected
- Indented lines are no longer collected as both body text and footer starts (body/footer separation now uses a single predicate)
- `stringify` now emits a blank line before the footer section, per spec rule 8 (`footer-leading-blank`)
- `--json` is now rejected for `lint` and `format` (exit 2) instead of being silently ignored while
  still printing plain text
- Running only `--from-env` now reports a missing command instead of `unknown command '--from-env'`
- `examples/github-actions/commit-lint.yml` now skips merge commits (`--no-merges`): the
  `refs/pull/N/merge` checkout makes HEAD a merge commit whose `Merge ...` subject fails
  Conventional Commits, so the reference workflow would have failed on every pull request.
  It also passes the full message (`%B`) instead of the subject only.
- Header types containing whitespace or stray parentheses (e.g. `feat api: x`, `feat): x`) are
  now rejected: previously the whole prefix was accepted as the type and `lint` returned 0,
  although the spec requires the type to be a single noun
- Diagnostics with an empty `actual` now render `(empty)` instead of producing `got .`
- A header ending with a bare colon (`feat:`) now reports `EmptyDescription` instead of
  `MissingColonSpace`, matching the actual missing element
- `demo` now rejects extra arguments/options with exit code 2 instead of silently ignoring them
- Unknown `--`-prefixed CLI arguments are now rejected (exit code 2) instead of being silently dropped from the message
- Body text placed directly after the header (no blank line) is now preserved instead of being discarded
- Scope whitespace is now normalized (trimmed) consistently with the type field
- `MissingColonSpace` diagnostic column is now `offset + 1`, consistent with the other four variants
  (previously reported one column past the offending colon)
- `--from-env` now takes precedence over positional message arguments instead of silently
  concatenating both into a single malformed message; missing `MOON_CC_MESSAGE` yields exit code 2
- Scope text containing nested parentheses (e.g. `feat(a(b)): x`) is now rejected instead of
  producing an invalid header such as `feat(a(b): x` from `format`
- A breaking marker separated from the scope by whitespace, followed by extra characters, or
  duplicated (e.g. `feat(api)! : x`, `feat(api)!x: y`, `feat(api)!!: x`) is now rejected instead
  of silently dropping the marker and any suffix text

### Changed

- The parser uses `find_footer_start` in `body.mbt` to split the body and footers at a single shared boundary.
- CLI logic split into independent `cli/` package; `cmd/main` is a thin entrypoint

## Initial prototype - 2026-12-06

### Added

- Initial Conventional Commits 1.0.0 parser
- Structured diagnostics (6 error variants; 5 emitted by the parser, `InvalidFooter` reserved for caller-side strict validation)
- JSON output
- Official spec conformance report
- 22 tests across 4 compile targets
