import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_state.dart';
import 'package:jarwo_terminal_mobile/bloc/session/changes_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/session/changes_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/banner/connection_banner.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/agent_edits_view.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_part.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';

/// What changed, in two lists. "This agent": its own edits, to accept or to
/// put back (a PC that has them). "All changes": the folder's working tree as
/// Git sees it, to read; a file's diff is fetched when it is opened, and
/// counts show only for complete diffs.
@RoutePage()
class ChangesScreen extends StatefulWidget {
  const ChangesScreen({super.key, required this.sessionId, this.onDraft});
  final String sessionId;

  /// Puts a request about [path] into the session's composer (Chat).
  final void Function(String? path, bool proceed)? onDraft;

  @override
  State<ChangesScreen> createState() => _ChangesScreenState();
}

class _ChangesScreenState extends State<ChangesScreen> {
  late final ChangesCubit _changes;
  late final AgentEditsCubit _edits;

  /// The PC keeps a list of the agent's edits.
  late final bool _decides;
  late bool _agent = _decides;
  Timer? _again;

  @override
  void initState() {
    super.initState();
    final pc = context.read<TerminalCubit>();
    _changes = ChangesCubit(pc, widget.sessionId);
    _edits = AgentEditsCubit(pc, widget.sessionId);
    _decides = pc.state.capabilities.contains(AgentEditsCubit.capability);
    unawaited(_initialLoad());
    _again = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_connected) return;
      if (_agent) {
        if (!_edits.state.deciding && !_edits.state.loading) {
          unawaited(_edits.load(code: true));
        }
      } else if (!_changes.state.loading && _changes.state.open.isEmpty) {
        unawaited(_changes.load(quiet: true));
      }
    });
  }

  bool _tabChosen = false;
  Future<void> _initialLoad() async {
    if (_decides) {
      await _edits.load(code: true);
      if (!mounted ||
          _tabChosen ||
          _edits.state.error != null ||
          _edits.state.files.isNotEmpty) {
        return;
      }
      setState(() => _agent = false);
    }
    await _changes.load();
  }

  bool get _connected => context.read<TerminalCubit>().state.connected;

  @override
  void dispose() {
    _again?.cancel();
    unawaited(_edits.close());
    unawaited(_changes.close());
    super.dispose();
  }

  void _show({required bool agent}) {
    _tabChosen = true;
    if (_agent == agent) return;
    setState(() => _agent = agent);
    unawaited(agent ? _edits.load(code: true) : _changes.load());
  }

  void _ask(String path) {
    context.router.pop();
    widget.onDraft!(path, false);
  }

  void _discuss() {
    final draft = widget.onDraft;
    context.router.pop();
    if (draft != null) {
      draft(null, false);
    } else {
      context.openSession(widget.sessionId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TerminalCubit>().state;
    final session = state.session(widget.sessionId);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: ShellTitle(
          title: context.uiText('Perubahan', 'Changes'),
          subtitle: [
            if (session != null && session.projectName.isNotEmpty)
              session.projectName,
            connectionText(context, state),
          ].join(' / '),
          connected: state.connected,
        ),
        actions: [
          IconButton(
            tooltip: context.uiText('Bahas di chat', 'Discuss in chat'),
            icon: const Icon(Icons.chat_bubble_outline, size: 22),
            onPressed: _discuss,
          ),
          IconButton(
            tooltip: context.uiText('Muat ulang', 'Reload'),
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                unawaited(_agent ? _edits.load(code: true) : _changes.load()),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            ConnectionBanner(state),
            Expanded(
              child: _agent
                  ? BlocBuilder<AgentEditsCubit, AgentEditsState>(
                      bloc: _edits,
                      builder: (context, edits) => _agentPage(
                        context,
                        edits,
                        busy:
                            (session?.alive ?? false) &&
                            const ['busy', 'ask'].contains(session!.status),
                      ),
                    )
                  : BlocBuilder<ChangesCubit, ChangesState>(
                      bloc: _changes,
                      builder: (context, changes) => _allPage(
                        context,
                        changes,
                        canDiff: state.capabilities.contains('file_diff'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget get _tabs => !_decides
      ? const SizedBox(height: 16)
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: _Tabs(
            agent: _agent,
            onChanged: (v) => _show(agent: v),
          ),
        );

  /// A list's page while it has nothing to list.
  Widget _instead(Widget child) => Column(
    children: [
      _tabs,
      Expanded(child: child),
    ],
  );

  Widget _agentPage(
    BuildContext context,
    AgentEditsState edits, {
    required bool busy,
  }) {
    if (edits.error != null) {
      return _instead(
        _Problem(
          message: uiErrorText(context, edits.error!),
          onRetry: () => _edits.load(code: true),
        ),
      );
    }
    if (edits.files.isEmpty) {
      return _instead(
        edits.loading
            ? const Center(child: CircularProgressIndicator())
            : EmptyMessage(
                context.uiText(
                  'Tidak ada perubahan dari agen yang menunggu.',
                  'No changes from this agent are waiting.',
                ),
                icon: Icons.task_alt,
              ),
      );
    }
    return AgentEditsView(
      edits: _edits,
      busy: busy,
      top: _tabs,
      onAllChanges: () => _show(agent: false),
      onAsk: widget.onDraft == null ? null : _ask,
    );
  }

  Widget _allPage(
    BuildContext context,
    ChangesState changes, {
    required bool canDiff,
  }) {
    if (changes.loading) {
      return _instead(const Center(child: CircularProgressIndicator()));
    }
    if (changes.error != null) {
      return _instead(
        _Problem(
          message: uiErrorText(context, changes.error!),
          onRetry: _changes.load,
        ),
      );
    }
    if (changes.files.isEmpty) {
      return _instead(
        EmptyMessage(
          context.uiText(
            'Tidak ada perubahan file Git.',
            'No Git file changes.',
          ),
          icon: Icons.task_alt,
        ),
      );
    }
    final rows = _rows(changes, canDiff);
    final counts = changes.counts;
    return ListView.builder(
      itemCount: rows.length + 1,
      itemBuilder: (context, i) => i == 0
          ? _Summary(
              top: _tabs,
              files: changes.files.length,
              added: counts?.$1,
              removed: counts?.$2,
            )
          : rows[i - 1],
    );
  }

  /// Files, then the open files' parts, as one lazy list.
  List<Widget> _rows(ChangesState changes, bool canDiff) {
    final rows = <Widget>[];
    for (final file in changes.files) {
      final path = file.path;
      final diff = changes.diffs[path];
      final open = changes.open.contains(path);
      final complete = diff != null && diff.complete;
      rows.add(
        _FileRow(
          path: path,
          status: file.status,
          oldPath: file.oldPath,
          open: open,
          added: complete ? diff.added : null,
          removed: complete ? diff.removed : null,
          onTap: canDiff ? () => unawaited(_changes.toggle(path)) : null,
        ),
      );
      if (!open || diff == null) continue;
      if (diff.loading) {
        rows.add(
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        );
        continue;
      }
      if (diff.error != null) {
        rows.add(DiffNote(uiErrorText(context, diff.error!)));
        continue;
      }
      if (diff.binary) {
        rows.add(
          DiffNote(
            context.uiText(
              'File biner. Diff teks tidak tersedia.',
              'This is a binary file. A text diff is unavailable.',
            ),
          ),
        );
        continue;
      }
      if (diff.hunks.isEmpty) {
        rows.add(
          DiffNote(
            context.uiText(
              'Tidak ada diff teks yang bisa ditampilkan.',
              'No text diff to display.',
            ),
          ),
        );
      }
      for (final hunk in diff.hunks) {
        rows.add(DiffPart(hunk: hunk, path: path));
      }
      if (diff.truncated) {
        rows.add(
          DiffNote(
            context.uiText(
              'Diff terlalu besar; hanya sebagian ditampilkan. Tinjau lengkap di PC.',
              'Showing part of the diff. Review the full diff on the PC.',
            ),
          ),
        );
      }
      if (widget.onDraft != null) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: OutlinedButton(
              onPressed: () => _ask(path),
              child: Text(
                context.uiText(
                  'Minta ubah file ini…',
                  'Request changes to this file…',
                ),
              ),
            ),
          ),
        );
      }
    }
    return rows;
  }
}

/// "This agent" and "All changes".
class _Tabs extends StatelessWidget {
  const _Tabs({required this.agent, required this.onChanged});
  final bool agent;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget tab(String label, bool value) => Expanded(
      child: Semantics(
        button: true,
        selected: agent == value,
        child: Material(
          color: agent == value
              ? scheme.surfaceContainerHighest
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onChanged(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 42),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: agent == value
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          tab(context.uiText('Dari agen ini', 'This agent'), true),
          tab(context.uiText('Semua perubahan', 'All changes'), false),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.top,
    required this.files,
    this.added,
    this.removed,
  });
  final Widget top;
  final int files;
  final int? added, removed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          top,
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.uiText(
                      '$files file berubah',
                      '$files changed ${files == 1 ? 'file' : 'files'}',
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (added != null && removed != null)
                  DiffCounts(added!, removed!),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              context.uiText(
                'Semua edit di folder ini, bukan hanya dari agen ini.',
                'Every edit in this folder, not only this agent’s.',
              ),
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.path,
    required this.status,
    required this.oldPath,
    required this.open,
    required this.onTap,
    this.added,
    this.removed,
  });
  final String path, status, oldPath;
  final bool open;
  final VoidCallback? onTap;
  final int? added, removed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = path.split('/').last;
    final folder = path.length > name.length
        ? path.substring(0, path.length - name.length - 1)
        : '';
    return Semantics(
      expanded: open,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            children: [
              Icon(
                onTap == null
                    ? Icons.insert_drive_file_outlined
                    : open
                    ? Icons.expand_more
                    : Icons.chevron_right,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (folder.isNotEmpty || oldPath.isNotEmpty)
                      Text(
                        oldPath.isNotEmpty
                            ? context.uiText('Dari $oldPath', 'From $oldPath')
                            : folder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (added != null && removed != null)
                DiffCounts(added!, removed!)
              else
                Text(
                  status,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => unawaited(onRetry()),
            child: Text(context.uiText('Coba lagi', 'Try again')),
          ),
        ],
      ),
    ),
  );
}
