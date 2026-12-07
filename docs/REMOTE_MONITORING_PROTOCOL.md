# Remote monitoring extensions

Mobile keeps its existing pairing, session navigation, composer, theme and
Terminal view. These extensions require rebuilding both mobile and Buddy.
Buddy source in this checkout is `D:\Dev\OrangePi\apps\jarwo-buddy`.

## Approval hooks

Buddy advertises `permissions` and includes a `permissions` array in its
authenticated `sessions` snapshot. Each item has `id` (terminal session),
`permission_id` (one live hook request), `tool`, `command`, `cwd`, `reason`,
`deadline_ms`, and the supported `options`. RPC `request_id` is independent
of the hook identity.

Live creation uses `permission {permission: {...}}`; removal uses
`permission_settled {permission_id}`. The phone can request a replacement
snapshot with `permissions`; broadcast `lagged` reconciles both sessions
and permissions as well as terminal output.

After actually displaying the card or Android notification, the phone sends
`permission_ack {id, permission_id}`. PC and phone acknowledgements are
idempotent. A visible phone card may keep the hook pending when the notch
declines to display it, within the existing 108-second decision timeout.
No display acknowledgement is itself an approval.

An explicit click sends `permission_answer {id, permission_id, decision,
request_id}`. The reply carries `accepted: true|false`. Only `allow` and
`deny` are supported; the PC checks session identity, deadline and options,
then uses the existing one-shot hook pipe. PC/phone races cannot answer the
same hook twice. Failure, timeout or disconnect never queues a replay.

`AskUserQuestion` hooks expose no allow/deny options; they retain the
existing PC/Terminal question path. Agents without supported hooks keep
their existing CLI menu/Terminal fallback. Mobile never guesses an approval
by sending a number or Enter through this extension.

## Notifications

Live `session_event` messages carry `id`, `event_id`, `kind`, and `text`.
Hook `Stop` produces a turn-complete event without changing the session's
existing idle state. `PostToolUseFailure` produces an error event. Mobile
deduplicates event identities; older servers retain status-transition
notifications. Initial/reconnected snapshots establish a notification baseline.

Android uses its existing foreground service and channels. Hook notifications
offer Izinkan/Tolak/Buka; actions contain an unpredictable one-shot nonce,
validated natively before forwarding any decision. An exported launcher
Intent containing guessed request IDs cannot submit an approval. On cold
start, lost authentication, an expired request or lost native nonce, the tap
opens the session for a fresh review. iOS background delivery is unchanged.

## Review

Capabilities `summary`, `files`, `file_diff` enable the existing session menu
entries. `summary {id, request_id}` returns `markdown` and `truncated`.
`files {id, request_id}` returns `root` and `changes`, with each row containing
`path`, `status`, and `old_path` for renames. Legacy two-element change rows
remain readable by mobile.

`file_diff {id, path, request_id}` returns `patch`, `binary`, `truncated`,
`path`, `status`, and `old_path`. Paths are relative to the repository root,
must name a current change, and must resolve inside the session folder.
Deleted paths validate their existing ancestor. Git runs read-only with
literal pathspecs, external diff/textconv disabled, an eight-second timeout,
and a 256 KiB output limit. Untracked/unborn new files use a bounded text
preview; binary data is never rendered as a text diff.

Todo progress comes from the latest valid TodoWrite/update_plan tool payload
in the actual transcript. No progress is inferred from terminal text.
Minta ubah and Oke, lanjut return to the existing composer and preserve its
draft. The owner must still press Kirim.

## Verification boundary

Core tests cover request identity, duplicate decisions, expiry, disconnect,
reconnect baselines, broadcast loss, event deduplication, task snapshots,
diff parsing, draft preservation and screenshot retry. Native checks cover
hook ACK/decision behavior and notification nonce validation. Kotlin and
Buddy compilation checks do not replace physical-phone testing.

No APK build, installation or Buddy restart is performed by this change.
