# Jarwo Terminal Mobile implementation

Owner brief and approved mockups are copied to `docs/buddy/`. Source platform base: `D:/Dev/flutter/my_template`, Flutter 3.38.5. Work is isolated in its own repository, without template history, caches, environment assets or authentication examples.

- [x] Copy platform base; rename identity; retain dev/staging/prod flavors.
- [x] Test core pairing validation, authentication, revocation, reconnect, snapshots and input limits against a real local WebSocket fixture.
- [x] Implement typed wire models, secure credential storage and a connection Cubit. Serialize incoming frames, guard stale sockets, never queue input across reconnects.
- [x] Implement home, pairing QR/manual, fixed-size ANSI terminal, new session sheet, explicit stop/resume and permission guidance using the actual CLI menu; device validation remains manual.
- [ ] Build and verify the arm64 production release APK for manual installation. Record evidence in `PROGRESS.md`.

Latest owner instructions: mobile only; PC is left untouched. Automated tests cover core only, without widget/component tests. Deliver a release APK for the owner to install manually, without ADB installation. Background notifications remain a separate design decision. UI extensions stay capability-gated against the existing PC protocol.
