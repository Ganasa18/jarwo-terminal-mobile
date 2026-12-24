# Jarwo Mobile design review

These PNGs show one example workspace at 390 × 844 logical pixels. Names, commands, times, test results, and counts are illustrative. No command was sent to a desktop. English labels follow the brief. Keep the existing Indonesian and English localization in Flutter.

| [Chat](Chat.png) | [Tasks](Tasks.png) | [Activity](Activity.png) | [More](More.png) |
|---|---|---|---|
| ![Conversation](Chat.png) | ![Issue list](Tasks.png) | ![Attention queue](Activity.png) | ![Secondary tools](More.png) |

## Feature preservation matrix

The baseline comes from the current Flutter working tree and the local Jarwo Terminal source. A connected desktop's authenticated capability list determines availability. The older Buddy build has fewer routes.

| Workflow | Existing behavior to keep | Proposed interaction and limits |
|---|---|---|
| Pair and reconnect | QR or eight digits over Tailscale and WSS. Store the paired token in secure storage. Authenticate with `hello`. Keep TLS checks, pings, bounded retries, and snapshot recovery. | [Offline](Offline.png) dates the last known state. Disable remote actions until a fresh authenticated snapshot reconciles sessions and permissions. Never replay input or a command. |
| Navigate | The current shell uses an indexed stack. Text drafts are session-scoped in shared preferences. Pending images stay in memory. | Retain a navigation stack and scroll position per tab. Restore the active workspace and session only after checking the desktop snapshot. Keep unsent drafts local and protect sensitive text. |
| Find and start work | Workspace and session snapshots, agent discovery, folder selection, spawn, resume, handoff, stop, forget. | [Sessions](Sessions.png) uses a full-width drawer on phones. Search and pin locally. [New session](New-session.png) starts an installed agent in a registered workspace. Confirm ending or forgetting a session. |
| Continue work | Transcript, terminal fallback, per-session composer, image uploads, CLI menus, token usage, and agent-specific submission behavior. | [Chat](Chat.png) and [light mode](Chat-light.png) group tool calls and expose detail on demand. Stop should interrupt the current turn where supported. Keep process termination separate. Only show dictation when available. Existing upload accepts images, with Android camera, gallery and paste paths. Other file types require a new contract. |
| Direct CLI | Attach, detach, input, named keys, byte sequences and fresh snapshots on gaps. | [Terminal](Terminal.png) uses the same session. Hide the composer, keep the accessory row optional and respect the keyboard inset. Never resize the desktop PTY automatically. No delta resume cursor was found for reattachment. |
| Track work | Pipeline v1 supplies cards, criteria, dependencies, session references, notes and revisions. Existing blueprints, interviews, reviews, orchestration and settings stay reachable. | [Tasks](Tasks.png) defaults to a vertical list. [Task details](Task-details.png) opens evidence or chat. Retain board access on expanded displays. Desktop includes QA and review fields that the mobile card parser currently omits. Only show individual checks, times and progress when explicitly reported. |
| Decide | Permission IDs, expiry, options, display acknowledgement, one-shot answer, settlement, event deduplication, Android notifications and terminal question fallback. | [Activity](Activity.png) groups exceptions and links to their source. [Permission](Permission.png) requires an explicit decision. Revalidate session, deadline and options, lock during submission, and remove settled requests. Acknowledgement never grants permission. Do not assume push delivery on iOS. |
| Inspect work | Summary, changed paths, read-only bounded diffs, rename metadata, binary and truncation flags. | [Changes](Changes.png) expands one unified hunk at a time. Counts require complete evidence. Never attribute all workspace edits to one agent. Folder selection does not authorize general file access. Repository browsing, editing, history and Git writes need separate desktop support. |
| Review images | Design sets, versions, PNG retrieval, zoom, and text replies. | [Design review](Design-review.png) uses the original Sessions PNG. Compare available versions. Store region coordinates relative to the unmodified image with its version and screen ID. Preview feedback for the selected session before sending. Annotations are proposed client behavior. No new Canvas or autonomous agent action is implied. |
| Investigate QA | Desktop pipeline cards can carry tester, findings, retry counts and QA notes. | [QA monitor](QA.png) illustrates a tester report. Show actual notes or link to the tester session. Distinguish test failures from infrastructure failures. No mobile route for VM video or control was found. Future streaming requires authorization and must stop offscreen. |
| Advanced tools | Usage, handoff, pairing, preferences and pipeline management remain available. | [More](More.png) keeps them out of daily chat. Hide unsupported actions and explain unavailable features. |

## Source checks and implementation order

1. Preserve [pairing](../../lib/domain/pairing.dart), [credential storage](../../lib/infrastructure/credential_store.dart), [transport](../../lib/modules/sessions/controllers/terminal_cubit.dart) and [shell state](../../lib/modules/home/views/shell_page.dart). Cross-check desktop `apps/jarwo-terminal/src/routes/ws/` and `ui/src/shared/styles/tokens.css`. Use desktop surface, text, muted text, focus and slate accent roles. Reserve semantic color for state and pair it with icons or words.
2. Move existing sessions into Chat, then integrate [Pipeline](../../lib/infrastructure/pipeline_api.dart) and approvals. Preserve operation IDs, revision checks and status queries for ambiguous results. Do not extend Pipeline retry semantics to raw terminal input.
3. Add review and QA views behind capability checks. Verify the actual desktop build before relying on [monitoring](../REMOTE_MONITORING_PROTOCOL.md) or the [Pipeline proposal](../PIPELINE_TERMINAL_INTEGRATION.md). The local desktop checkout already implements Pipeline routes described as pending in that document.

## Validation still required after design approval

- Exercise Flutter at 360 × 800, 375 × 812, 390 × 844, 412 × 915, 430 × 932 and both tablet orientations. Check keyboard, rotation, larger text, screen readers, long paths, long history, large patches and independent tab restoration.
- Pair with a real authorized desktop. Test multiple agents, delayed replies, duplicate events, expired and competing approvals, foreground recovery, network loss, desktop restart, QA failures and unsupported capabilities. Confirm no input or destructive action is replayed.

## Implementation status (2026-12-19)

| Screen | Status |
| --- | --- |
| Chat, Tasks, Activity, More, Sessions drawer | Built. Tap the session title for views, agent, PC, branch and process actions. The terminal shortcut keeps the current session and draft. |
| Permission | Built: `permission_page.dart`, with a second confirmation for risky commands. |
| Changes | Built: `changes_page.dart`, lazy per-file diffs with hunk line numbers. |
| Terminal | Built: tab bar hidden, sticky Ctrl and Alt, foldable control row. |
| Offline | Built: last-sync time and Retry now, from `TerminalState.syncedMs`. |
| Design review | Full-screen review, region marking and Before/After comparison. Switch images at the same zoom and pan. Return to the current proposal to approve or revise it. |
| QA monitor | Inside task details: real QA fields from the card, with no VM preview because no protocol exists. |
| Task details | Sessions, reviewer findings, QA and work history added. |

Desktop `routes/ws/designs.rs` returns up to 30 sets from `domains/design/review.rs`. Compare appears only for matching session, title, unique screen name and theme. A proposal uses the closest lower proposal version. A result uses the latest matching proposal that predates the result, since desktop numbers the two kinds independently. The previous image loads on demand. A match does not establish approval.

The shell and QA task tests cover every size listed above at text scales 1 and 1.3. The active Chat header and design comparison also have dedicated tests at 360 × 800 and scale 1.3. Testing on a real device over Tailscale and running `tool/pipeline_live_check.dart` against a paired desktop remain open.
