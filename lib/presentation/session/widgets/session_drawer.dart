import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/banner/connection_banner.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/new_session_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_tile.dart';

/// Whether [session] runs inside the workspace at [path] (empty: any).
bool inWorkspace(TerminalSession session, String path) {
  if (path.isEmpty) return true;
  String norm(String p) =>
      p.replaceAll('\\', '/').replaceFirst(RegExp(r'/+$'), '').toLowerCase();
  final root = norm(path), cwd = norm(session.cwd);
  return cwd == root || cwd.startsWith('$root/');
}

/// Recent, pinned and running sessions, workspace switching, search and
/// new sessions. Full width on phones.
class SessionDrawer extends StatefulWidget {
  const SessionDrawer({super.key});

  @override
  State<SessionDrawer> createState() => _SessionDrawerState();
}

class _SessionDrawerState extends State<SessionDrawer> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(TerminalSession s, TerminalState state) {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    return [
      s.id,
      state.sessionTitle(s, english: context.english),
      s.detail,
      s.projectName,
      s.branch,
      s.cwd,
      state.agent(s.agent)?.name ?? s.agent,
    ].any((v) => v.toLowerCase().contains(query));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TerminalCubit>().state;
    final scope = context.watch<ShellCubit>().state;
    final width = MediaQuery.sizeOf(context).width;
    // By start, newest first: output must not reorder the list.
    const recent = bySessionStart;
    final sessions =
        state.sessions
            .where((s) => inWorkspace(s, scope.workspace) && _matches(s, state))
            .toList()
          ..sort(recent);
    final pinned = [
      for (final s in sessions)
        if (scope.pinned.contains(s.id)) s,
    ];
    final rest = sessions.where((s) => !scope.pinned.contains(s.id));
    final waiting = [
      for (final s in rest)
        if (s.alive && (s.status == 'ask' || state.permissionFor(s.id) != null))
          s,
    ];
    final active = [
      for (final s in rest)
        if (!waiting.contains(s) && !state.isFinished(s)) s,
    ];
    final finished = rest.where(state.isFinished).take(20).toList();
    final empty = sessions.isEmpty;

    Widget section(String label, List<TerminalSession> list) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        SessionGroups(
          key: ValueKey(label),
          sessions: list,
          state: state,
          searching: _search.text.trim().isNotEmpty,
          expand: list == waiting || list == pinned,
        ),
      ],
    );

    return Drawer(
      width: min(width, 440),
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      context.uiText('Sesi', 'Sessions'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ConnectionBanner(state),
            if (state.workspaces.isNotEmpty)
              _WorkspaceButton(state: state, path: scope.workspace),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: context.uiText('Cari sesi', 'Search sessions'),
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.uiText('Hapus', 'Clear'),
                          onPressed: () => setState(_search.clear),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  if (pinned.isNotEmpty)
                    section(context.uiText('Disematkan', 'Pinned'), pinned),
                  if (waiting.isNotEmpty)
                    section(
                      context.uiText('Butuh jawaban', 'Needs a reply'),
                      waiting,
                    ),
                  if (active.isNotEmpty)
                    section(context.uiText('Berjalan', 'Active'), active),
                  if (finished.isNotEmpty)
                    section(context.uiText('Terakhir', 'Recent'), finished),
                  if (empty)
                    EmptyMessage(
                      _search.text.isNotEmpty
                          ? context.uiText(
                              'Tidak ada sesi yang cocok.',
                              'No matching sessions.',
                            )
                          : state.connected
                          ? context.uiText(
                              'Belum ada sesi di workspace ini.',
                              'No sessions in this workspace yet.',
                            )
                          : context.uiText(
                              'Daftar sesi muncul setelah PC tersambung.',
                              'Sessions appear once your PC is connected.',
                            ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: state.connected
                    ? () => unawaited(showNewSession(context))
                    : null,
                icon: const Icon(Icons.add),
                label: Text(context.uiText('Sesi baru', 'New session')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceButton extends StatelessWidget {
  const _WorkspaceButton({required this.state, required this.path});
  final TerminalState state;
  final String path;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    leading: const Icon(Icons.folder_outlined),
    title: Text(
      workspaceName(context, state, path),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontWeight: FontWeight.w600),
    ),
    trailing: const Icon(Icons.unfold_more),
    onTap: () => unawaited(_pick(context)),
  );

  Future<void> _pick(BuildContext context) async {
    final shell = context.read<ShellCubit>();
    final pipeline = context.read<PipelineCubit>();
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (value, label, detail) in [
              ('', context.uiText('Semua workspace', 'All workspaces'), ''),
              for (final w in state.workspaces)
                (w.path, w.name.isEmpty ? w.path : w.name, w.path),
            ])
              ListTile(
                title: Text(label),
                subtitle: detail.isEmpty
                    ? null
                    : Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                trailing: value == path ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(sheet).pop(value),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    shell.selectWorkspace(picked);
    if (picked.isNotEmpty) pipeline.selectRoot(picked);
  }
}
