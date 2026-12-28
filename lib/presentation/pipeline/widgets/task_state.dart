import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// How a task stands, in the owner's words.
class TaskState {
  const TaskState(
    this.icon,
    this.text,
    this.detail, {
    this.color,
    this.rank = 9,
  });
  final IconData icon;

  /// Coloured; empty for a task nothing happens to.
  final String text;
  final String detail;
  final Color? color;

  /// What needs the owner first, then what is furthest.
  final int rank;

  bool get forOwner => rank == 0;
}

/// The session's agent, "Claude Code"; empty when the PC no longer lists it.
String agentOf(TerminalState terminal, String session) {
  final s = session.isEmpty ? null : terminal.session(session);
  return s == null ? '' : terminal.agent(s.agent)?.name ?? s.agent;
}

/// The agent of this session cannot go on without the owner.
bool asksOwner(TerminalState terminal, String session) {
  final s = session.isEmpty ? null : terminal.session(session);
  return s != null &&
      s.alive &&
      (s.status == 'ask' || terminal.permissionFor(session) != null);
}

/// The session that works on [c] now.
String sessionOf(PipelineCard c) => switch (c.status) {
  'review' when c.reviewer.isNotEmpty => c.reviewer,
  'qa' when c.tester.isNotEmpty => c.tester,
  _ => c.session,
};

/// An agent works on it at this moment.
bool atWork(PipelineCard c) =>
    c.locked ||
    c.status == 'review' && c.reviewer.isNotEmpty ||
    c.status == 'qa' && c.tester.isNotEmpty;

TaskState taskState(
  InterfaceLanguage l,
  PipelineSnapshot p,
  PipelineCard c,
  TerminalState terminal,
) {
  final session = sessionOf(c);
  final agent = agentOf(terminal, session);
  if (atWork(c) && asksOwner(terminal, session)) {
    return TaskState(
      Icons.help_outline,
      l.text('Menunggu jawabanmu', 'Waiting for your answer'),
      agent,
      color: AppColors.ask,
      rank: 0,
    );
  }
  switch (c.status) {
    case 'terblokir':
      return TaskState(
        Icons.pause_circle_outline,
        l.text('Berhenti', 'Stopped'),
        c.notes.lastOrNull ??
            l.text('menunggu arahanmu', 'waiting for your direction'),
        color: AppColors.ask,
        rank: 0,
      );
    case 'review' when c.forOwner:
      return TaskState(
        Icons.visibility_outlined,
        l.text('Menunggu kamu periksa', 'Waiting for your review'),
        '',
        color: AppColors.ask,
        rank: 0,
      );
    case 'review':
      return c.reviewer.isEmpty
          ? TaskState(
              Icons.schedule,
              '',
              l.text('Menunggu pemeriksa', 'Waiting for a reviewer'),
              rank: 2,
            )
          : TaskState(
              Icons.visibility_outlined,
              l.text('Sedang diperiksa', 'Under review'),
              agent,
              color: AppColors.busy,
              rank: 2,
            );
    case 'qa':
      return c.tester.isEmpty
          ? TaskState(
              Icons.schedule,
              '',
              l.text('Menunggu giliran diuji', 'Waiting to be tested'),
              rank: 1,
            )
          : TaskState(
              Icons.science_outlined,
              l.text('Sedang diuji', 'Being tested'),
              agent,
              color: AppColors.busy,
              rank: 1,
            );
    case 'dikerjakan':
      return TaskState(
        Icons.autorenew,
        l.text('Sedang ditulis', 'Being written'),
        agent,
        color: AppColors.busy,
        rank: 3,
      );
    case 'selesai':
      return const TaskState(
        Icons.check_circle_outline,
        '',
        '',
        color: AppColors.done,
      );
  }
  final after = [
    for (final d in c.deps)
      if (p.card(d)?.status != 'selesai') p.card(d)?.title ?? d,
  ];
  return TaskState(
    Icons.radio_button_unchecked,
    '',
    after.isEmpty
        ? l.text('Siap dikerjakan', 'Ready to start')
        : after.length == 1
        ? l.text('Setelah ${after.first}', 'After ${after.first}')
        : l.text(
            'Setelah ${after.first} dan ${after.length - 1} tugas lain',
            'After ${after.first} and ${after.length - 1} more',
          ),
  );
}
