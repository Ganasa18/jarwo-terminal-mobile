# Mobile monitoring implementation plan

> Execution: implementation inline using executing-plans; independent read-only reviews used for approval and Android action safety.

**Goal:** Complete monitoring and review actions while preserving the existing mobile design and navigation.

**Architecture:** Keep TerminalCubit as the authenticated transport. Put permission coordination, task extraction, review models and notification deduplication in independent Dart units. Reuse MenuCard styling, CodeBlock, existing session menus and Android notification channels. Inspect Buddy before implementing its wire contracts; no simulated permission acknowledgements.

**Tech stack:** Flutter/Dart, bloc, WebSocket RPC, Android Kotlin.

**Approved design:** `docs/superpowers/specs/2026-11-01-mobile-monitoring-design.md` (owner approved in conversation).

## 1. Baseline and integration discovery

- [x] Run existing core tests with Dart; use an escalated test runner if subprocess restrictions prevent the ordinary runner.
- [x] Locate Buddy source, inspect its AGENTS.md, remote handlers, hook answer API, projects state and transcript shapes. Verified local source: D:\Dev\OrangePi\apps\jarwo-buddy; old P: path is unavailable.
- [x] Preserve the current uncommitted files. Repository has no commits, so a worktree cannot carry its current source; work directly in the authorized workspace without staging unrelated files.

## 2. Structured progress and review data

Files: `lib/domain/session_review.dart`, `test/session_review_test.dart`, `lib/presentation/session_review.dart`, `lib/presentation/session_page.dart`.

- [x] Write and run failing tests for latest TodoWrite/update_plan snapshots, malformed data, empty plan clearing, revision draft preservation and unified-diff line classification.
- [x] Implement task extraction from actual transcript tool arguments: TodoWrite `todos` uses `content/status`, update_plan `plan` uses `step/status`. Accept pending, in_progress, completed; ignore malformed snapshots rather than inventing tasks.
- [x] Show tasks through the existing Ringkasan menu and use completed/total for available progress. Keep summary Markdown when supported and explicit empty/loading/error states.
- [x] Connect file detail to verified Buddy payloads, with binary/truncated/rename/new-file handling and existing CodeBlock highlighting.
- [x] Revision action returns to the existing composer and appends file context to the existing draft; never sends automatically.
- [x] Run the Flutter test runner for the complete core suite (Dart-only test cannot load the existing xterm chat tests). Final result: 55 passed.

## 3. Permission transport and presentation

Files: new `lib/domain/permissions.dart`, `lib/bloc/terminal_cubit.dart`, `lib/domain/models.dart`, new permission card/coordinator files, existing home/session pages; corresponding Buddy files after source inspection.

- [x] Write failing protocol tests for exact request identity, option validation, expiry, concurrency and disconnect without replay using a real loopback WebSocket fixture.
- [x] Implement the verified Buddy hook contract with correlated RPC. Carry session identity and permission identity end to end; reject stale, duplicate and unsupported decisions at PC.
- [x] Share one in-flight answer coordinator between session card, home row and notification. Mark success only after server acknowledgement; refresh stale/expired requests.
- [x] Reuse existing card shape and theme for real metadata/deadline. Preserve CLI-menu and Terminal fallback on older servers; block ordinary composer messages during pending questions.
- [x] Run permission and existing protocol tests.

## 4. Android events and actions

Files: `lib/domain/session_alerts.dart`, `test/session_alerts_test.dart`, `lib/app.dart`, `lib/infrastructure/background.dart`, `android/app/src/main/kotlin/com/template/my_template/{BackgroundService,MainActivity}.kt`.

- [x] Write failing tests for first-sync baseline, reconnect baseline, repeated status frames, completion/error changes, removed sessions and consecutive requests.
- [x] Implement deterministic alert tracking using actual identities/version fields when available; use session transitions as a legacy fallback without replay on reconnect.
- [x] Extend existing notification bridge for ask/question/done/error and permission actions. Android pending intents must retain the exact permission identity; cold-start/deep-link actions must never replay on resume.
- [x] Route notification decisions through the shared answer coordinator; if not authenticated open session for refresh rather than submitting a deferred decision.
- [x] Run alert/protocol tests and inspect Android compilation diagnostics if a check can run without an APK build.

## 5. Verification and handoff

- [x] Format changed Dart files and run analyzer on `lib test`.
- [x] Run relevant core tests; exclude the existing screenshot generator which writes to an obsolete external scratch directory.
- [x] Review diff for accidental theme/navigation/composer changes, speculative capabilities and unconfirmed success states.
- [x] Update PROGRESS.md and README with actual completed behavior, integration requirements and verification results. Keep the approved no-build instruction; no APK build, installation, Buddy restart or deployment.

Final evidence: 55 Flutter core tests passed; lib/test analyzer each reported 0 findings; 12 Rust core harness tests passed; Buddy cargo check --tests passed; Kotlin source compilation and native one-shot nonce test passed. No APK build, installation, Buddy restart, commit or merge performed. Physical-phone tests remain owner handoff.
