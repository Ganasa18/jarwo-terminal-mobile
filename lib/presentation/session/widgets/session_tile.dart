import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/dialog/forget_session_dialog.dart';
import 'package:jarwo_terminal_mobile/core/components/motion/motion.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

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

/// The mark in front of a session: what it does now.
(IconData, Color) sessionLook(
  BuildContext context,
  TerminalState state,
  TerminalSession s,
) {
  final muted = Theme.of(context).colorScheme.onSurfaceVariant;
  if (state.permissionFor(s.id) != null) {
    return (Icons.gpp_maybe_outlined, AppColors.ask);
  }
  if (!s.alive || s.status == 'done') {
    return (Icons.stop_circle_outlined, muted);
  }
  if (state.hasFinishedReply(s)) {
    return (Icons.check_circle_outline, AppColors.done);
  }
  return switch (s.status) {
    'ask' => (Icons.help_outline, AppColors.ask),
    'busy' => (Icons.autorenew, AppColors.busy),
    _ => (Icons.radio_button_unchecked, muted),
  };
}

/// What a session is about, under its project: the project is not repeated.
String sessionName(
  BuildContext context,
  TerminalState state,
  TerminalSession s,
) {
  final title = state.sessionTitle(s, english: context.english);
  if (title.isNotEmpty && title != 'Terminal' && title != s.projectName) {
    return title;
  }
  return s.branch.isNotEmpty ? s.branch : context.uiText('Sesi', 'Session');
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
    final scope = context.watch<ShellCubit>().state;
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
      String name(TerminalSession s) => sessionName(context, state, s);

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
          color: asking > 0 ? AppColors.ask : null,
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
    final (icon, color) = sessionLook(context, state, s);
    final agent = state.agent(s.agent)?.name;
    final title =
        label ??
        (s.projectName.isEmpty
            ? state.sessionTitle(s, english: context.english)
            : s.projectName);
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
          onTap: () => context.openSession(s.id),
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
    final client = context.read<TerminalCubit>();
    final canForget = state.capabilities.contains('forget');
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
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
    if (choice == 'pin') context.read<ShellCubit>().togglePin(session.id);
    if (choice == 'forget' &&
        await confirmForgetSession(context, client, session) &&
        context.mounted) {
      context.closeSession(session.id);
    }
  }
}
