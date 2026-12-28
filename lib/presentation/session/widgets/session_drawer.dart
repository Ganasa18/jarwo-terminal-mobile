import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/core/components/widgets.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/new_session_sheet.dart';

/// Whether [session] runs inside the workspace at [path] (empty: any).
bool inWorkspace(TerminalSession session, String path) {
  if (path.isEmpty) return true;
  String norm(String p) =>
      p.replaceAll('\\', '/').replaceFirst(RegExp(r'/+$'), '').toLowerCase();
  final root = norm(path), cwd = norm(session.cwd);
  return cwd == root || cwd.startsWith('$root/');
}

/// What a session is doing, in a few words.
String sessionStatusText(
  BuildContext context,
  TerminalState state,
  TerminalSession s,
) {
  if (state.permissionFor(s.id) != null) {
    return context.uiText('Minta izin', 'Needs permission');
  }
  if (!s.alive || s.status == 'done') {
    return context.uiText('Sesi berhenti', 'Session stopped');
  }
  if (state.hasFinishedReply(s)) {
    return context.uiText('Selesai menjawab', 'Reply finished');
  }
  return switch (s.status) {
    'ask' => context.uiText('Menunggu jawaban', 'Needs a reply'),
    'busy' => context.uiText('Bekerja', 'Working'),
    _ => context.uiText('Siap menerima pesan', 'Ready for a message'),
  };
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
    final scope = ShellPage.of(context);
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
    final shell = ShellPage.maybeOf(context);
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
    if (picked != null) shell?.selectWorkspace(picked);
  }
}

/// Collapse repeated project labels, keeping the recency order of each
/// project's first appearance. Session IDs stay separate even for two
/// identically named CLI sessions on the same branch.
class SessionGroups extends StatelessWidget {
  const SessionGroups({
    super.key,
    required this.sessions,
    required this.state,
    this.searching = false,
    this.expand = false,
    this.limit,
  });

  final List<TerminalSession> sessions;
  final TerminalState state;
  final bool searching, expand;
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final scope = ShellPage.of(context);
    final groups = <String, List<TerminalSession>>{};
    for (final s in sessions) {
      final project = s.projectName;
      final key = project.isEmpty
          ? 'session:${s.id}'
          : 'project:${project.toLowerCase()}';
      (groups[key] ??= []).add(s);
    }

    Widget tile(TerminalSession s, {String? label}) => SessionTile(
      key: ValueKey(s.id),
      session: s,
      state: state,
      selected: scope.active == s.id,
      pinned: scope.pinned.contains(s.id),
      label: label,
    );

    Widget group(List<TerminalSession> list) {
      if (list.length == 1) return tile(list.first);
      final project = list.first.projectName;
      final active = list.any((s) => s.id == scope.active);
      final count = list.length;
      final busy = list.where((s) => s.alive && s.status == 'busy').length;
      final asking = list
          .where(
            (s) =>
                s.alive &&
                (s.status == 'ask' || state.permissionFor(s.id) != null),
          )
          .length;
      final labels = <String>[
        context.uiText('$count sesi', '$count sessions'),
        if (asking > 0)
          context.uiText('$asking butuh jawaban', '$asking need a reply')
        else if (busy > 0)
          context.uiText('$busy bekerja', '$busy working'),
      ];
      final names = <String, int>{};
      String name(TerminalSession s) {
        final title = state.sessionTitle(s, english: context.english);
        if (title.isNotEmpty && title != 'Terminal' && title != project) {
          return title;
        }
        return s.branch.isNotEmpty
            ? s.branch
            : context.uiText('Sesi', 'Session');
      }

      for (final s in list) {
        names.update(name(s), (n) => n + 1, ifAbsent: () => 1);
      }
      String label(TerminalSession s) {
        final title = name(s);
        if (names[title] == 1) return title;
        final suffix = s.id.substring(max(0, s.id.length - 6));
        return '#$suffix · $title';
      }

      return ExpansionTile(
        key: ValueKey((project, searching)),
        initiallyExpanded: searching || expand,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.only(left: 12),
        leading: Icon(
          active ? Icons.folder_open : Icons.folder_outlined,
          color: asking > 0 ? JarwoColors.ask : null,
        ),
        title: Text(
          project,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          labels.join(' · '),
          style: const TextStyle(fontSize: 13),
        ),
        children: [for (final s in list) tile(s, label: label(s))],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          for (final (i, list)
              in groups.values.take(limit ?? groups.length).indexed)
            Appear(
              key: ValueKey(list.first.projectName),
              order: i,
              child: group(list),
            ),
        ],
      ),
    );
  }
}

/// One session in a list: opens it in Chat, long-press for more.
class SessionTile extends StatelessWidget {
  const SessionTile({
    super.key,
    required this.session,
    required this.state,
    this.selected = false,
    this.pinned = false,
    this.label,
  });
  final TerminalSession session;
  final TerminalState state;
  final bool selected, pinned;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final scheme = Theme.of(context).colorScheme;
    final permission = state.permissionFor(s.id) != null;
    final (icon, color) = permission
        ? (Icons.gpp_maybe_outlined, JarwoColors.ask)
        : !s.alive || s.status == 'done'
        ? (Icons.stop_circle_outlined, scheme.onSurfaceVariant)
        : state.hasFinishedReply(s)
        ? (Icons.check_circle_outline, JarwoColors.done)
        : switch (s.status) {
            'ask' => (Icons.help_outline, JarwoColors.ask),
            'busy' => (Icons.autorenew, JarwoColors.busy),
            _ => (Icons.radio_button_unchecked, scheme.onSurfaceVariant),
          };
    final agent = state.agent(s.agent)?.name;
    final title =
        label ??
        (s.projectName.isEmpty ? state.sessionTitle(s, english: context.english) : s.projectName);
    final detail =
        s.detail.isNotEmpty && s.alive && s.detail != 'menunggu input'
        ? s.detail
        : sessionStatusText(context, state, s);
    // A gap between cards: the selected one's background must not touch
    // the card next to it.
    final card = Opacity(
      opacity: s.alive ? 1 : .72,
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => AppRoutes.openSession(context, s.id),
          onLongPress: () => unawaited(_actions(context)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  Icon(
                    pinned ? Icons.push_pin_outlined : icon,
                    color: pinned ? scheme.onSurface : color,
                    size: 22,
                    semanticLabel: sessionStatusText(context, state, s),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (agent != null && agent.isNotEmpty)
                              agent
                            else if (s.agent.isNotEmpty)
                              s.agent,
                            detail,
                            if (label != null && s.lastMs > 0)
                              MaterialLocalizations.of(context).formatTimeOfDay(
                                TimeOfDay.fromDateTime(
                                  DateTime.fromMillisecondsSinceEpoch(s.lastMs),
                                ),
                              ),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected ? Icons.check : Icons.chevron_right,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: card,
    );
  }

  Future<void> _actions(BuildContext context) async {
    final shell = ShellPage.maybeOf(context);
    final client = context.read<TerminalCubit>();
    final canForget = state.capabilities.contains('forget');
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (shell != null)
              ListTile(
                leading: Icon(
                  pinned ? Icons.push_pin : Icons.push_pin_outlined,
                ),
                title: Text(
                  pinned
                      ? context.uiText('Lepas sematan', 'Unpin')
                      : context.uiText('Sematkan', 'Pin'),
                ),
                onTap: () => Navigator.of(sheet).pop('pin'),
              ),
            if (canForget)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(context.uiText('Hapus sesi', 'Delete session')),
                onTap: () => Navigator.of(sheet).pop('forget'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'pin') shell?.togglePin(session.id);
    if (choice == 'forget' &&
        await confirmForgetSession(context, client, session)) {
      shell?.closeSession(session.id);
    }
  }
}
