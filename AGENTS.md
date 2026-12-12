# TapInstead

TapInstead is a Swift macOS menu bar utility for Magic Mouse tap-to-click and drag lock. Preserve macOS 11+, Apple Silicon and Intel support, app identity, and MIT attribution.

## Development

- Prefer minimal, maintainable solutions. Avoid unrelated refactoring and premature abstractions.
- Get approval for breaking changes, major architectural changes, or changes to release/signing configuration.
- Keep changes focused and preserve existing user edits. Keep app and hardware integration in `Sources/TapInstead/` and testable gesture logic in `Sources/TapInsteadLib/`.
- Preserve physical clicks, pointer movement, and scrolling. Balance synthetic button events and release drag state on disable, quit, or interruption. Check callback lifetime, thread safety, and reconnect behavior when changing touch handling.
- Keep touch callbacks lightweight, isolate private `MultitouchSupport` calls, and process input locally. Get approval for new dependencies, permissions, telemetry, network calls, or persistent input logging.
- Keep `README.md` concise and focused on core features, installation, setup, and essential usage. Update it when those topics materially change. Omit minor UI changes such as labels, punctuation, and dialog buttons.
- Update `docs/TESTING.md` when verification steps change. Commit, push, or release only when requested.

## Verification

- Add or update tests for changes to gesture logic. Run `./run_tests.sh` (or `swift test`) for code changes and `./build.sh` for app or packaging changes.
- Add regression tests for bug fixes where practical. Never weaken tests to hide failures.
- For packaging changes, also run `./build.sh --dmg` if its prerequisites are available. Follow `docs/TESTING.md` for manual Magic Mouse and Accessibility checks.
- Review the diff and report checks run, results, and any unverified behavior.

## Communication

- Use terse, technical language. No filler or narrative summaries.
- Report changes, verification results, and remaining risks.
- Expand only when requested or necessary for correctness.
- Brevity applies to communication, not implementation quality.

## Graphify

- Use `graphify query "<question>" --budget 1000` for codebase discovery and cross-component changes. Skip for trivial or known-location edits.
- Use `graphify path` or `graphify explain` for focused lookups.
- Verify findings in source and tests. Fall back to targeted source reads if the graph is unavailable, incomplete, or stale.
- After source changes, run `graphify update .`
- If the graph is missing, run `graphify extract . --code-only` followed by `graphify cluster-only . --no-label`.
- If the CLI is unavailable, continue without it.
