# Structure

The layout follows the owner's `my_japan_tools`. A new file goes where its kind
goes, not into a folder per feature on top.

| Folder | What is in it |
| --- | --- |
| `lib/main.dart`, `bootstrap.dart`, `app.dart` | Start, dependency setup, the app widget and its lifecycle |
| `lib/injection/injector.dart` | `setupInjector()` registers what the app shares; `inject<T>()` reads it |
| `lib/routing/route.dart` | Every page and its address; `route.gr.dart` is generated |
| `lib/routing/app_navigation.dart` | Moves that take more than one push: show a tab, open a session |
| `lib/bloc/<area>/` | Cubits and their states |
| `lib/domain/cubit/` | What cubits build on: `SafeCubit`, `LoadCubit` |
| `lib/domain/models/<area>/` | Data as the app uses it. No Flutter widgets |
| `lib/domain/repositories/` | What the app may ask for, as interfaces |
| `lib/infrastructure/` | How it is done: storage, the PC, file transfers |
| `lib/core/components/` | Widgets used by more than one page |
| `lib/core/services/`, `core/utils/` | Notifications, reading the terminal, small helpers |
| `lib/presentation/<area>/` | One `*_screen.dart` per page, its parts in `widgets/` |
| `lib/theme/`, `lib/l10n/` | Colours and the interface language |

## State

- What comes from the PC or outlives a rebuild is in a cubit. A cubit never
  sees a `BuildContext`.
- One thing read once is a `LoadCubit<T>`: write `fetch()`, and the page
  switches over `Loading`, `Ready` and `Failed`.
- Larger states are `freezed` classes changed with `copyWith`. The ones that
  hold long lists use `equal: false`, so a terminal update is not compared
  item by item.
- `TerminalState.copyWith` keeps the last error. Pass `error: null` to clear it.
- `setState` stays for what only one widget knows: an open panel, a text
  field, a selection.
- Shared cubits (`TerminalCubit`, `PipelineCubit`, `GithubCubit`,
  `DecisionCubit`, `ShellCubit`, theme, language) are provided in `app.dart`. A page makes its own cubit and closes it.

## Routes

1. Give the widget `@RoutePage()` and a name ending in `Screen`, with
   "Screen" nowhere else in the name.
2. Add it to `tabPages()` (stays inside the tab) or `fullScreenPages()`
   (covers the tabs) in `route.dart`.
3. Run `make runner-build` and open it with `context.router.push(XRoute())`.

The four tabs (Chat, Work, GitHub, More) each keep their own stack. A new area
gets a view inside a tab, not a fifth tab.

## Text

Interface text is written in place as `context.uiText('Indonesian', 'English')`.
Text that a cubit needs gets the language passed in.

### Sizes

Pages that are read (a task, its road and steps, its details, a blueprint) take their type from `AppText` in `lib/theme/app_text.dart` and set no size of their own.

| Style | Size | Weight | For |
| --- | --- | --- | --- |
| `title` | 20 | 700 | What the page is about, once per page |
| `heading` | 14.5 | 700 | Opens a part of the page |
| `name` | 14.5 | 600 | The name of a row or a step |
| `body` | 14.5, line height 1.5 | 400 | Text to read |
| `sub` | 13, muted | 400 | Under a title or a name: state, who, how long |
| `code` | 12, monospace | 400 | A code such as ISS-014 |

The size says what a text is, and inside the content the weight does. A colour may be added for a state, a size may not. The sizes grow with the text size set on the phone.

## Not taken from my_japan_tools

- Its `HttpOverrides` accepts any TLS certificate. Here certificates are checked.
- Its bloc observer prints whole states. Here that would log terminal content,
  so only type names are printed, in debug builds.

## Checks

`make check` formats, analyzes, runs the tests, and runs the protocol check.

## Changes of an agent

`AgentEditsCubit` holds the edits a session's agent made and the decisions on them (accept, revert, undo; per part, per file or all). The chat's line under a turn (`TurnChangesLine`) and the Changes page (`AgentEditsView`) show the same list. The PC keeps the truth and answers one review request at a time, so the cubit sends its requests in a row. A PC without the capability `agent_edits_v1` gets the plain Git list (`ChangesCubit`). The messages are described in the PC repository, `docs/mobile/agent-edits.md`.

| Chat | Waiting | One file decided |
| --- | --- | --- |
| ![One line per turn](screenshots/agent-edits/chat-en.png) | ![Edits that wait for a decision](screenshots/agent-edits/review-en.png) | ![One file accepted](screenshots/agent-edits/partly-decided-id.png) |

## Run and log

The phone has no agent settings. `RunButton` sends `pipeline_orchestrate` with `parallel: 0`, which means the PC's own number, and never an agent. The settings of the PC arrive with the list of blueprints (`AgentSetup`) and are only shown.

`BlueprintListScreen` has two views: the blueprints, and the log of everything behind them. The log is drawn as a terminal (`presentation/pipeline/log/`): `WorkLogCubit` reads the workspaces in view and reads one again when the PC says it changed; `CardLogCubit` reads one task with what its agents ran, also every eight seconds while it is open. The PC sends kinds with values and `log_words.dart` turns them into words, so the log follows the language of the phone. A kind it does not know is shown as it came. New lines are followed until the owner scrolls up. The messages are described in the PC repository, `docs/mobile/work-log.md`.

| Tasks: one tap runs or pauses | The log of all blueprints | One task, with what its agents ran | A blueprint |
|---|---|---|---|
| ![Tasks with a Run button](screenshots/marks/tasks-en.png) | ![Log as a terminal](screenshots/run-log/log-en.png) | ![Log of one task](screenshots/run-log/log-task-en.png) | ![Progress, agents at work and the last lines](screenshots/road/blueprint-en.png) |

## Work: Inbox and Tasks

`WorkScreen` has two views of the same tasks. The Inbox (`inboxItems`) lists what needs the owner first, oldest on top, then the latest news of every task and what was answered from this phone. Tasks shows the lanes of the PC's board. Both read `BlueprintSummary.cards`, which a PC with the capability `work_inbox_v1` sends with its list of blueprints; no blueprint has to be opened. An older PC shows its permissions and questions, and asks to be updated for Tasks.

The project or session chosen in the bar (`WorkScope`) is for both views and is the same workspace the session drawer uses. The number on the tab counts every project, so a filter never hides that something waits.

A row grows into its page (`WorkItemScreen`, a `Hero` over the tabs). The slider decides: `Choice` says what each end does on the PC. The knob is neutral at rest and has the whole colour of the answer after the first bit of the swipe; colours are never mixed on the way. After a full swipe one colour rises from the bottom edge to the top (`RisePainter`), 0 to 100% of the screen in one movement; what the PC is doing, and what came of it, is said only then. A no that needs a reason asks for it first, and the same movement follows the send button. The colour stays until the PC has answered. When the PC refuses it goes back down and the note is kept. A decision carries the task's `updated`, so the PC refuses it when the task changed meanwhile, but not when another task did. Interview questions, tied votes and agent questions keep their own screens.

A task in a lane has a line below it, not a card. An icon with its own shape says how it stands, so it is never the colour alone, and under the title are its code and its state. The PC names what a task waits for by title; the row shows the code. A spinner in a button (`BusyMark`) takes the colour of the button's words.

| Swipe | The colour rises | A reason first | Sent |
| --- | --- | --- | --- |
| ![The knob in the colour of the answer](screenshots/marks/swipe-en.png) | ![Green covers two thirds of the page](screenshots/marks/rising-en.png) | ![What has to change](screenshots/marks/reason-en.png) | ![The changes were sent to the worker](screenshots/marks/sent-en.png) |

The PC sends the story of a task as kinds (`worker` `changes`), and the phone writes them in the language of its own setting. Only the agents' own notes are shown as they were written. The messages are described in the PC repository, `docs/mobile/work-inbox.md`.

| Inbox | Tasks | A task | Approved |
| --- | --- | --- | --- |
| ![What needs the owner is on top](screenshots/inbox/inbox-en.png) | ![The lanes of the board](screenshots/marks/tasks-en.png) | ![Where it is, the result and the slider](screenshots/road/approve-task-en.png) | ![Approved, three tasks can start](screenshots/marks/approved-en.png) |

## How far a task is

A PC with `pipeline_road_v1` sends a `Road` for every card of its board; issues worked as one package are one road, and one row in the Inbox and in Tasks (`cardItems`). The page of a task has one line for it instead of the raw story. `RoadScreen` shows the stations, `StageScreen` the steps of one of them, or of an earlier round of the work. A blueprint uses the same `RoadView` with its tasks counted per station. An older PC sends no roads, and these pages keep what they showed before.

It is information only: the phone draws what the PC lists anyway and asks for nothing more. The PC sends kinds, `road_words.dart` turns them into words.

`RoadView` draws its line once, when it opens, up to the station that is current; the ring around it grows when the line arrives. After that it only moves on when the PC reports progress. Nothing moves while it waits, and with reduced motion it is simply there.

`TaskAsks` shows what a task asks for now: the generator's criteria, what the owner changed in them, and apart from them what a reviewer or QA had fixed. Criteria only get a tick when the merged version meets all of them, as the PC knows the number and not which. The messages are described in the PC repository, `docs/mobile/pipeline-road.md`.

| The way in | The road | Steps of a station | After a revision |
| --- | --- | --- | --- |
| ![Task page with the pipeline line](screenshots/road/first-task-en.png) | ![Five stations, two reached](screenshots/road/first-road-en.png) | ![The issues of the package as steps](screenshots/road/first-stage-en.png) | ![What was asked for, and earlier rounds](screenshots/road/revised-stage-en.png) |

| It stopped | What changed in a task | A blueprint |
| --- | --- | --- |
| ![The station where it stopped](screenshots/road/stopped-road-en.png) | ![Criteria with who changed them](screenshots/road/details-en.png) | ![Tasks per station](screenshots/road/blueprint-en.png) |

## Pictures and changes in the chat

An agent often names a picture before it is made. `ChatImages` tells three cases apart by the answer of the PC. A file that is not there yet shows a waiting box and is asked for again every three seconds; after two minutes the box says it is not on the PC, and the phone still looks every 30 seconds while it is in view. Any other failure shows a button to try again. A picture that arrives takes the place of the box by itself.

A turn that is still running, or that stopped halfway, has no review from the PC yet. `liveChanges` reads the files from its edit steps, and the chat shows the same quiet line as under a finished turn. It goes away once the PC sends the review. The changes page opens the Git changes when the agent's own list is empty, and reads them again every five seconds.

| Pictures that are not there |
| --- |
| ![Not on the PC, could not load, and one that is being made](screenshots/marks/pictures-en.png) |
