import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/workspace.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_drawer.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_tile.dart';

/// The blueprints of every workspace, with the workspace's path.
List<(String, BlueprintSummary)> blueprintsOf(PipelineState pipeline) => [
  for (final b in pipeline.blueprints) (pipeline.root, b),
  for (final MapEntry(:key, :value) in pipeline.elsewhere.entries)
    for (final b in value.blueprints) (key, b),
];

String _name(Workspace w) => w.name.isEmpty ? w.path : w.name;

/// The project a session works for. A task's worker sits in a folder of its
/// own outside the project, so the board is asked first.
String projectRoot(
  TerminalState terminal,
  PipelineState pipeline,
  TerminalSession s,
) {
  for (final (root, b) in blueprintsOf(pipeline)) {
    if (b.cards?.any((c) => c.uses(s.id)) ?? false) return root;
  }
  final inside =
      terminal.workspaces.where((w) => inWorkspace(s, w.path)).toList()
        ..sort((a, b) => b.path.length.compareTo(a.path.length));
  return (inside.firstOrNull ??
              terminal.workspaces
                  .where((w) => w.name.isNotEmpty && w.name == s.workspace)
                  .firstOrNull)
          ?.path ??
      '';
}

/// What the Inbox and Tasks show: everything, a project, or one session.
class WorkScope {
  const WorkScope(this.terminal, this.pipeline, this.shell);

  factory WorkScope.of(BuildContext context) => WorkScope(
    context.watch<TerminalCubit>().state,
    context.watch<PipelineCubit>().state,
    context.watch<ShellCubit>().state,
  );

  final TerminalState terminal;
  final PipelineState pipeline;
  final ShellState shell;

  /// A project or session that is gone hides nothing.
  String get root => terminal.workspaces.any((w) => w.path == shell.workspace)
      ? shell.workspace
      : '';
  TerminalSession? get session => root.isEmpty || shell.workSession.isEmpty
      ? null
      : terminal.session(shell.workSession);

  bool shows(String itemRoot, Set<String> sessions) {
    if (root.isEmpty) return true;
    if (session case final s?) return sessions.contains(s.id);
    if (itemRoot.isNotEmpty) return itemRoot == root;
    return sessions.any((id) {
      final s = terminal.session(id);
      return s != null && projectRoot(terminal, pipeline, s) == root;
    });
  }

  String name(BuildContext context) {
    if (root.isEmpty) return context.uiText('Semua proyek', 'All projects');
    if (session case final s?) return sessionName(context, terminal, s);
    return _name(terminal.workspaces.firstWhere((w) => w.path == root));
  }
}

String projectName(TerminalState terminal, String root) {
  final w = terminal.workspaces.where((w) => w.path == root).firstOrNull;
  return w == null ? '' : _name(w);
}

/// Projects with agents at work first, their sessions under them. The choice
/// is one for the Inbox and Tasks.
Future<void> chooseProject(BuildContext context) async {
  final shell = context.read<ShellCubit>();
  final pipeline = context.read<PipelineCubit>();
  final scope = WorkScope(
    context.read<TerminalCubit>().state,
    pipeline.state,
    shell.state,
  );
  final terminal = scope.terminal;
  final sessions = <String, List<TerminalSession>>{};
  for (final s in terminal.sessions.toList()..sort(bySessionStart)) {
    if (!s.alive || s.status == 'done') continue;
    (sessions[projectRoot(terminal, pipeline.state, s)] ??= []).add(s);
  }
  final active = [
    for (final w in terminal.workspaces)
      if (sessions.containsKey(w.path)) w,
  ];
  final idle = [
    for (final w in terminal.workspaces)
      if (!sessions.containsKey(w.path)) w,
  ];
  final picked = await showModalBottomSheet<(String, String)>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .8,
    ),
    builder: (sheet) {
      final l = context.interfaceLanguage;
      final scheme = Theme.of(context).colorScheme;
      final chosen = (scope.root, scope.session?.id ?? '');
      Widget row(
        (String, String) value,
        String name,
        IconData icon, {
        Color? color,
        String under = '',
      }) => InkWell(
        onTap: () => Navigator.of(sheet).pop(value),
        child: Padding(
          padding: EdgeInsets.fromLTRB(value.$2.isEmpty ? 20 : 56, 11, 20, 11),
          child: Row(
            children: [
              Icon(icon, size: 22, color: color ?? scheme.onSurfaceVariant),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        height: 1.3,
                        fontWeight: value.$2.isEmpty
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    if (under.isNotEmpty)
                      Text(under, style: rowDetail(context)),
                  ],
                ),
              ),
              if (value == chosen)
                Icon(Icons.check, size: 22, color: scheme.onSurface),
            ],
          ),
        ),
      );
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 14),
          children: [
            row(
              ('', ''),
              l.text('Semua proyek', 'All projects'),
              Icons.layers_outlined,
            ),
            for (final w in active) ...[
              const Divider(height: 1),
              row(
                (w.path, ''),
                _name(w),
                Icons.folder_open,
                under: l.text(
                  '${sessions[w.path]!.length} sesi aktif',
                  sessions[w.path]!.length == 1
                      ? '1 active session'
                      : '${sessions[w.path]!.length} active sessions',
                ),
              ),
              for (final s in sessions[w.path]!)
                if (sessionLook(context, terminal, s) case (
                  final icon,
                  final color,
                ))
                  row(
                    (w.path, s.id),
                    sessionName(context, terminal, s),
                    icon,
                    color: color,
                  ),
            ],
            for (final w in idle) ...[
              const Divider(height: 1),
              row(
                (w.path, ''),
                _name(w),
                Icons.folder_outlined,
                under: l.text('Tidak ada sesi aktif', 'No active sessions'),
              ),
            ],
          ],
        ),
      );
    },
  );
  if (picked == null) return;
  shell.selectWorkspace(picked.$1, session: picked.$2);
  if (picked.$1.isNotEmpty) pipeline.selectRoot(picked.$1);
}
