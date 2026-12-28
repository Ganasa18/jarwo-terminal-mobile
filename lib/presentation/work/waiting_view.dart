import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/activity/decision_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/activity/decision.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/waiting.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_switch.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// What waits for the owner, in every project, and what was answered from
/// this phone.
class WaitingView extends StatelessWidget {
  const WaitingView({super.key});

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final answered = context.watch<DecisionCubit>().state;
    final l = context.interfaceLanguage;
    final waiting = waitingFor(
      context,
      terminal,
      context.watch<PipelineCubit>().state,
      DateTime.now().millisecondsSinceEpoch,
    );
    final lost =
        !terminal.connected && terminal.phase != ConnectionPhase.unpaired;
    return Scaffold(
      appBar: shellAppBar(
        context,
        title: l.text('Pekerjaan', 'Work'),
        subtitle:
            '${l.text('Semua proyek', 'All projects')} / '
            '${connectionText(context, terminal)}',
        bottom: workSwitch(context, WorkView.waiting),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final client = context.read<TerminalCubit>();
          if (terminal.connected) {
            client.refresh();
            await context.read<PipelineCubit>().loadEverywhere();
          } else {
            await client.retryNow();
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (lost) ...[
              PlainRow(
                leading: Icon(
                  Icons.wifi_off,
                  size: 22,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: l.text(
                  'Koneksi ke PC terputus',
                  'Lost the connection to your PC',
                ),
                detail: terminal.error == null
                    ? l.text(
                        'Agen di PC tetap berjalan. Daftar ini mungkin sudah berubah.',
                        'Agents on the PC keep running. This list may be out of date.',
                      )
                    : uiErrorText(context, terminal.error!),
              ),
              const SizedBox(height: 8),
            ],
            if (waiting.isNotEmpty)
              BoxCard(
                child: Column(
                  children: [
                    for (final (i, w) in waiting.indexed) ...[
                      if (i > 0) const Divider(height: 1),
                      _item(context, w),
                    ],
                  ],
                ),
              )
            else if (!lost)
              const _Calm(),
            if (answered.isNotEmpty) ...[
              SectionTitle(l.text('Sudah kamu jawab', 'Answered by you')),
              for (final d in answered) _answer(context, d),
            ],
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, Waiting w) => PlainRow(
    padding: const EdgeInsets.all(14),
    leading: Icon(
      w.icon,
      size: 22,
      color: AppColors.ink(context, AppColors.ask),
    ),
    title: w.title,
    titleLines: 5,
    code: w.command,
    detail: w.where,
    trailing: FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      onPressed: () => w.open(context),
      child: Text(w.button),
    ),
    onTap: () => w.open(context),
  );

  Widget _answer(BuildContext context, Decision d) {
    final (title, answer) = _said(context, d);
    return PlainRow(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      leading: Icon(
        Icons.check,
        size: 22,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      title: title,
      titleStyle: const TextStyle(fontSize: 15),
      detail: answer,
      trailing: Text(whenText(context, d.at), style: rowDetail(context)),
    );
  }

  (String, String) _said(BuildContext context, Decision d) {
    final l = context.interfaceLanguage;
    switch (d.kind) {
      case DecisionKind.permission:
        final who = d.who.isEmpty ? l.text('Agen', 'An agent') : d.who;
        return (
          d.subject.isEmpty
              ? l.text('$who memakai ${d.tool}', '$who uses ${d.tool}')
              : l.text(
                  '$who menjalankan ${d.subject}',
                  '$who runs ${d.subject}',
                ),
          d.value == 'allow'
              ? l.text('Diizinkan sekali', 'Allowed once')
              : l.text('Ditolak', 'Denied'),
        );
      case DecisionKind.answer:
        return (
          d.subject.isEmpty
              ? l.text('Pertanyaan agen', 'An agent’s question')
              : d.subject,
          d.value == InterviewQuestion.skip
              ? l.text('Dilewati', 'Skipped')
              : d.value,
        );
      case DecisionKind.review:
        final stage = d.who == 'ui'
            ? l.text('Desain', 'Design')
            : stageLabel(context, d.who);
        return (
          '$stage · ${d.subject}',
          switch (d.value) {
            'setuju' => l.text('Disetujui', 'Approved'),
            'revisi' => l.text('Minta revisi', 'Asked for changes'),
            _ => l.text('Ditolak', 'Rejected'),
          },
        );
    }
  }
}

class _Calm extends StatelessWidget {
  const _Calm();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 52, 4, 40),
    child: Column(
      children: [
        Icon(
          Icons.check_circle_outline,
          size: 44,
          color: AppColors.ink(context, AppColors.done),
        ),
        const SizedBox(height: 14),
        Text(
          context.uiText(
            'Tidak ada yang menunggu kamu',
            'Nothing is waiting for you',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          context.uiText(
            'Agen tetap bekerja. HP berbunyi kalau ada yang perlu kamu jawab.',
            'The agents keep working. Your phone rings when something needs an answer.',
          ),
          textAlign: TextAlign.center,
          style: rowDetail(context).copyWith(fontSize: 14.5, height: 1.45),
        ),
      ],
    ),
  );
}
