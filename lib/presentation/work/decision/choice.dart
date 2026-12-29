import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_card.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';

/// How a decision ended on the PC: its words, or why it did not happen.
class Outcome {
  const Outcome(this.did, [this.under = '']) : error = '';
  const Outcome.failed(this.error) : did = '', under = '';
  final String did, under, error;
  bool get ok => error.isEmpty;
}

/// The two ends of the slider for one item, and what each does on the PC.
class Choice {
  const Choice({
    required this.yes,
    required this.no,
    required this.doing,
    required this.onYes,
    this.refusing = '',
    this.onNo,
    this.question = '',
    this.answers = const [],
    this.onReason,
  });
  final String yes, no;

  /// What the page says while the PC carries it out.
  final String doing, refusing;
  final Future<Outcome> Function(BuildContext context) onYes;

  /// No, at once; null when it asks for a reason first ([onReason]).
  final Future<Outcome> Function(BuildContext context)? onNo;
  final String question;
  final List<String> answers;
  final Future<Outcome> Function(BuildContext context, String reason)? onReason;

  /// Null: nothing to decide here.
  static Choice? of(BuildContext context, WorkItem item) {
    if (!item.needsYou) return null;
    if (item.permission != null) return _permission(context, item);
    final c = item.card;
    if (c == null) return null;
    return c.blocked ? _blocked(context, item, c) : _review(context, item, c);
  }

  /// Whether the PC can take it now.
  static bool reachable(BuildContext context, WorkItem item) =>
      item.permission != null
      ? context.watch<TerminalCubit>().state.connected
      : context.watch<PipelineCubit>().state.canAct(PipelineCaps.control);

  static Choice _review(BuildContext context, WorkItem item, WorkCard c) {
    final l = context.interfaceLanguage;
    return Choice(
      yes: l.text('Setujui', 'Approve'),
      no: l.text('Tolak', 'Reject'),
      doing: l.text('Menyetujui', 'Approving'),
      onYes: (context) async {
        // Read before the PC moves them on.
        final next = _freed(context, item, c);
        final (outcome, now) = await _act(context, item, c, _move('selesai'));
        if (!outcome.ok) return outcome;
        return switch (now) {
          'qa' => Outcome(
            l.text('Disetujui', 'Approved'),
            l.text('Sekarang diuji QA', 'QA tests it now'),
          ),
          'dikerjakan' => Outcome(
            l.text('Disetujui', 'Approved'),
            l.text(
              'Bentrok dengan tugas lain, worker memperbaiki',
              'It conflicts with another task; the worker fixes it',
            ),
          ),
          _ => Outcome(
            l.text('Disetujui', 'Approved'),
            next == 0
                ? ''
                : l.text(
                    '$next tugas lain bisa mulai',
                    next == 1
                        ? '1 more task can start'
                        : '$next more tasks can start',
                  ),
          ),
        };
      },
      question: l.text('Apa yang harus diperbaiki?', 'What has to change?'),
      answers: [
        l.text('Hasilnya salah', 'The result is wrong'),
        l.text('Belum lengkap', 'Not complete'),
        l.text('Tampilannya kurang pas', 'It does not look right'),
      ],
      onReason: (context, reason) => _revise(context, item, c, reason),
    );
  }

  static Choice _blocked(BuildContext context, WorkItem item, WorkCard c) {
    final l = context.interfaceLanguage;
    return Choice(
      yes: l.text('Coba lagi', 'Try again'),
      no: l.text('Beri arahan', 'Give direction'),
      doing: l.text('Memulai lagi', 'Starting again'),
      onYes: (context) async {
        final (outcome, _) = await _act(context, item, c, _move('dikerjakan'));
        return outcome.ok
            ? Outcome(l.text('Dikerjakan lagi', 'Back at work'))
            : outcome;
      },
      question: l.text('Apa arahanmu?', 'What is your direction?'),
      onReason: (context, reason) => _revise(context, item, c, reason),
    );
  }

  static Choice _permission(BuildContext context, WorkItem item) {
    final l = context.interfaceLanguage;
    Future<Outcome> answer(BuildContext context, String value) async {
      try {
        await context.read<TerminalCubit>().answerPermission(
          item.permission!,
          value,
        );
        return Outcome(
          value == 'allow'
              ? l.text('Diizinkan', 'Allowed')
              : l.text('Ditolak', 'Denied'),
        );
      } on Object catch (error) {
        return Outcome.failed(
          context.mounted ? uiErrorText(context, error) : '$error',
        );
      }
    }

    return Choice(
      yes: l.text('Izinkan', 'Allow'),
      no: l.text('Tolak', 'Deny'),
      doing: l.text('Mengizinkan', 'Allowing'),
      refusing: l.text('Menolak', 'Denying'),
      onYes: (context) => answer(context, 'allow'),
      onNo: (context) => answer(context, 'deny'),
    );
  }

  static (String, Json) _move(String status) =>
      ('pipeline_card_move', {'status': status});

  static Future<Outcome> _revise(
    BuildContext context,
    WorkItem item,
    WorkCard c,
    String reason,
  ) async {
    final (outcome, _) = await _act(context, item, c, (
      'pipeline_card_revise',
      {'notes': reason},
    ));
    return outcome;
  }

  /// One decision on the task as this page showed it: the PC refuses it when
  /// the task changed meanwhile. Returns where the task stands now.
  static Future<(Outcome, String)> _act(
    BuildContext context,
    WorkItem item,
    WorkCard c,
    (String, Json) what,
  ) async {
    final (type, params) = what;
    final unknown = context.uiText(
      'Hasil belum diketahui. Jangan kirim ulang; HP akan menanyakan PC.',
      'Result unknown. Do not resend; the phone will ask the PC.',
    );
    final result = await context.read<PipelineCubit>().act(
      PipelineCaps.control,
      PipelineAction(type, {
        'root': item.root,
        'name': item.blueprint,
        'id': c.id,
        'expected_updated': c.updated,
        ...params,
      }, key: 'decide:${item.key}'),
      label: c.title,
    );
    return (
      switch (result.kind) {
        OutcomeKind.done => const Outcome(''),
        OutcomeKind.failed => Outcome.failed(
          context.mounted
              ? uiErrorText(context, StateError(result.message))
              : result.message,
        ),
        OutcomeKind.unknown => Outcome.failed(unknown),
      },
      result.opened?.snapshot?.card(c.id)?.status ?? '',
    );
  }

  /// The tasks that wait for this one alone.
  static int _freed(BuildContext context, WorkItem item, WorkCard c) =>
      blueprintsOf(context.read<PipelineCubit>().state)
          .where((b) => b.$1 == item.root && b.$2.name == item.blueprint)
          .expand((b) => b.$2.cards ?? const <WorkCard>[])
          .where(
            (x) =>
                x.status == 'backlog' &&
                x.after.length == 1 &&
                x.after.first == c.title,
          )
          .length;
}
