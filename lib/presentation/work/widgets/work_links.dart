import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_body.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// Where the page of a task leads: its files, chats, tests, the tasks behind
/// it, and everything else about it. [files] is how many changed, once known.
List<WorkLink> workLinks(BuildContext context, WorkItem item, int? files) {
  final l = context.interfaceLanguage;
  final c = item.card;
  return [
    ?filesLink(context, item, files),
    ?chatLink(context, item),
    if (c != null && c.tested)
      (
        Icons.science_outlined,
        l.text('Hasil uji', 'Test results'),
        () => _open(context, item, CardTestRoute.new),
      ),
    if (c != null && c.unlocks.isNotEmpty)
      (
        Icons.link,
        l.text(
          '${c.unlocks.length} tugas menunggu ini',
          c.unlocks.length == 1
              ? '1 task waits for this'
              : '${c.unlocks.length} tasks wait for this',
        ),
        () => unawaited(
          _pick(context, [
            for (final title in c.unlocks) (Icons.schedule, title, null),
          ]),
        ),
      ),
    if (c != null)
      (
        Icons.article_outlined,
        l.text('Detail tugas', 'Task details'),
        () => unawaited(_details(context, item)),
      ),
  ];
}

/// What its worker changed; null without such a session or files.
WorkLink? filesLink(BuildContext context, WorkItem item, int? files) {
  final l = context.interfaceLanguage;
  final terminal = context.read<TerminalCubit>().state;
  final session = item.card?.session ?? '';
  if (session.isEmpty ||
      files == 0 ||
      terminal.session(session) == null ||
      !terminal.capabilities.contains('files')) {
    return null;
  }
  return (
    Icons.edit_note,
    files == null
        ? l.text('File yang diubah', 'Changed files')
        : l.text(
            '$files file diubah',
            files == 1 ? '1 file changed' : '$files files changed',
          ),
    () =>
        unawaited(context.router.push<void>(ChangesRoute(sessionId: session))),
  );
}

/// The conversations of its agents that the PC still lists.
WorkLink? chatLink(BuildContext context, WorkItem item) {
  final c = item.card;
  final terminal = context.read<TerminalCubit>().state;
  final chats = [
    for (final (id, name) in [
      if (c == null) (item.permission?.sessionId ?? '', ''),
      if (c != null) ...[
        (c.session, 'Worker'),
        (c.reviewer, 'Reviewer'),
        (c.tester, 'QA'),
      ],
    ])
      if (id.isNotEmpty && terminal.session(id) != null) (id, name),
  ];
  if (chats.isEmpty) return null;
  return (
    Icons.forum_outlined,
    context.uiText('Chat lengkap', 'Full chat'),
    () => unawaited(_openChat(context, chats)),
  );
}

Future<void> _openChat(
  BuildContext context,
  List<(String, String)> chats,
) async {
  final id = chats.length == 1
      ? chats.first.$1
      : await _pick(context, [
          for (final (id, name) in chats) (Icons.chat_bubble_outline, name, id),
        ]);
  if (id != null && context.mounted) context.openSession(id);
}

/// Each issue of a package has details of its own.
Future<void> _details(BuildContext context, WorkItem item) async {
  final id = item.cards.length < 2
      ? item.card!.id
      : await _pick(context, [
          for (final c in item.cards) (Icons.article_outlined, c.title, c.id),
        ]);
  if (id == null || !context.mounted) return;
  _open(context, item, TaskRoute.new, id: id);
}

/// A short list from the bottom; a row without a value only informs.
Future<String?> _pick(
  BuildContext context,
  List<(IconData, String, String?)> rows,
) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * .7,
  ),
  builder: (sheet) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        for (final (icon, title, value) in rows)
          ListTile(
            leading: Icon(icon),
            title: Text(title),
            onTap: value == null ? null : () => Navigator.of(sheet).pop(value),
          ),
      ],
    ),
  ),
);

/// The page of one task of an opened blueprint. A blueprint opened only for
/// it is left again with the page.
void _open(
  BuildContext context,
  WorkItem item,
  PageRouteInfo Function({Key? key, required String name, required String id})
  page, {
  String? id,
}) {
  final pipeline = context.read<PipelineCubit>()..selectRoot(item.root);
  final before = pipeline.state.openName;
  unawaited(pipeline.open(item.blueprint));
  unawaited(
    context.router
        .push<void>(page(name: item.blueprint, id: id ?? item.card!.id))
        .then((_) {
          if (before != item.blueprint) pipeline.leave(item.blueprint);
        }),
  );
}
