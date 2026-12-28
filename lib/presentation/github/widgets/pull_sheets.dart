import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/github/pull_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/github_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/write_bar.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// Approve, ask for changes, or only comment; the comments on lines go too.
Future<void> showReview(BuildContext context, PullCubit pull) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _Review(pull),
  );
  if ((sent ?? false) && context.mounted) {
    tell(context, context.uiText('Review terkirim', 'Review sent'));
  }
}

class _Review extends StatefulWidget {
  const _Review(this.pull);
  final PullCubit pull;

  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  /// GitHub lets nobody approve or refuse their own.
  late final bool _own = widget.pull.state.pull!.row.mine;
  late String _verdict = _own ? 'comment' : 'approve';
  final _note = TextEditingController();
  bool _sending = false;

  /// Said in the sheet: a message below it would cover its button.
  Object? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      await widget.pull.review(_verdict, _note.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final drafts = widget.pull.state.drafts.length;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.text('Kirim review', 'Send your review'), style: pageTitle),
            const SizedBox(height: 10),
            if (!_own) ...[
              _choice(
                'approve',
                l.text('Setujui', 'Approve'),
                l.text('PR ini boleh digabung', 'This PR may be merged'),
              ),
              _choice(
                'changes',
                l.text('Minta perubahan', 'Ask for changes'),
                l.text(
                  'Belum boleh digabung sampai diperbaiki',
                  'It may not be merged until it is fixed',
                ),
              ),
            ],
            _choice(
              'comment',
              l.text('Komentar saja', 'Comment only'),
              _own
                  ? l.text(
                      'GitHub tidak mengizinkan kamu menyetujui PR sendiri',
                      'GitHub does not let you approve your own PR',
                    )
                  : l.text(
                      'Tanpa menyetujui atau menolak',
                      'Without approving or refusing',
                    ),
            ),
            const SizedBox(height: 10),
            NoteField(
              controller: _note,
              hint: _noteNeeded(drafts)
                  ? l.text('Catatan', 'A note')
                  : l.text('Catatan, boleh kosong', 'A note, may be empty'),
            ),
            if (drafts > 0) ...[
              const SizedBox(height: 12),
              Text(
                l.text(
                  '$drafts komentarmu di file ikut terkirim.',
                  drafts == 1
                      ? 'Your comment in the files is sent with it.'
                      : 'Your $drafts comments in the files are sent with it.',
                ),
                style: rowDetail(context),
              ),
            ],
            if (_error != null) _Refused(_error!),
            const SizedBox(height: 14),
            ListenableBuilder(
              listenable: _note,
              builder: (context, _) => FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                onPressed:
                    _sending || _noteNeeded(drafts) && _note.text.trim().isEmpty
                    ? null
                    : () => unawaited(_send()),
                child: BusyLabel(switch (_verdict) {
                  'approve' => l.text('Kirim persetujuan', 'Send approval'),
                  'changes' => l.text(
                    'Kirim permintaan perubahan',
                    'Send the request for changes',
                  ),
                  _ => l.text('Kirim komentar', 'Send comment'),
                }, busy: _sending),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _noteNeeded(int drafts) =>
      _verdict == 'changes' || _verdict == 'comment' && drafts == 0;

  Widget _choice(String verdict, String name, String what) {
    final scheme = Theme.of(context).colorScheme;
    final on = verdict == _verdict;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: on,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _sending ? null : () => setState(() => _verdict = verdict),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                on ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                size: 24,
                color: on ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(name, style: rowTitle),
                    Text(what, style: rowDetail(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What merging does and what stands in its way, before it is done.
Future<void> showMerge(BuildContext context, PullCubit pull) async {
  final merged = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _Merge(pull),
  );
  if ((merged ?? false) && context.mounted) {
    tell(
      context,
      context.uiText(
        'PR #${pull.number} sudah digabung',
        'PR #${pull.number} is merged',
      ),
    );
  }
}

class _Merge extends StatefulWidget {
  const _Merge(this.pull);
  final PullCubit pull;

  @override
  State<_Merge> createState() => _MergeState();
}

class _MergeState extends State<_Merge> {
  bool _sending = false;

  /// Said in the sheet: a message below it would cover its button.
  Object? _error;

  Future<void> _merge(PullRequest p) async {
    setState(() => _sending = true);
    try {
      await widget.pull.merge(p.ways.first);
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    // The one that was read when the sheet opened: that commit is merged.
    final p = widget.pull.state.pull!;
    final r = p.row;
    final good = AppColors.ink(context, AppColors.done);
    final bad = AppColors.ink(context, AppColors.qa);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.text('Gabungkan ke ${p.base}?', 'Merge into ${p.base}?'),
              style: pageTitle,
            ),
            const SizedBox(height: 4),
            Text(
              '#${r.number} ${r.title}',
              style: rowDetail(context).copyWith(fontSize: 14.5),
            ),
            const SizedBox(height: 14),
            if (checksText(l, p.checks) case final text?)
              FactRow(
                switch (p.checks.sum) {
                  'fail' => Icons.highlight_off,
                  'wait' => Icons.autorenew,
                  _ => Icons.check_circle_outline,
                },
                switch (p.checks.sum) {
                  'fail' => bad,
                  'wait' => AppColors.ink(context, AppColors.busy),
                  _ => good,
                },
                text,
              ),
            switch (r.conflicts) {
              false => FactRow(
                Icons.check_circle_outline,
                good,
                l.text(
                  'Tidak bentrok dengan ${p.base}',
                  'No conflicts with ${p.base}',
                ),
              ),
              true => FactRow(
                Icons.call_split,
                bad,
                l.text(
                  'Bentrok dengan ${p.base}. Minta agen merapikannya dulu.',
                  'Conflicts with ${p.base}. Ask an agent to sort it out first.',
                ),
              ),
              null => FactRow(
                Icons.schedule,
                muted,
                l.text(
                  'GitHub masih memeriksa bentrokan. Coba lagi sebentar.',
                  'GitHub is still checking for conflicts. Try again soon.',
                ),
              ),
            },
            if (r.draft)
              FactRow(
                Icons.edit_outlined,
                muted,
                l.text('PR ini masih draf', 'This PR is still a draft'),
              )
            else if (p.blocked)
              FactRow(
                Icons.lock_outline,
                bad,
                l.text(
                  'Aturan repo belum terpenuhi, misalnya review yang kurang',
                  'A rule of the repository is not met, such as a missing review',
                ),
              ),
            if (r.mine)
              FactRow(
                Icons.info_outline,
                muted,
                l.text(
                  'Ini PR buatanmu sendiri. GitHub tidak mengizinkan kamu menyetujuinya, tapi kamu tetap bisa menggabungkannya.',
                  'This PR is your own. GitHub does not let you approve it, but you can still merge it.',
                ),
              ),
            if (_error != null) _Refused(_error!),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: p.mergeable && !_sending
                  ? () => unawaited(_merge(p))
                  : null,
              child: BusyLabel(l.text('Gabungkan', 'Merge'), busy: _sending),
            ),
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                minimumSize: const Size(0, 48),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.text('Batal', 'Cancel')),
            ),
          ],
        ),
      ),
    );
  }
}

class _Refused extends StatelessWidget {
  const _Refused(this.error);
  final Object error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      uiErrorText(context, error),
      style: bodyText.copyWith(color: AppColors.ink(context, AppColors.qa)),
    ),
  );
}

/// "5 tests passed", "Tests failed: lint"; null without tests.
String? checksText(InterfaceLanguage l, PullChecks c) => switch (c.sum) {
  'fail' => l.text(
    'Tes gagal: ${c.failed.join(', ')}',
    'Tests failed: ${c.failed.join(', ')}',
  ),
  'wait' => l.text(
    '${c.wait} tes masih berjalan',
    c.wait == 1 ? '1 test is running' : '${c.wait} tests are running',
  ),
  'pass' => l.text(
    '${c.pass} tes lulus',
    c.pass == 1 ? '1 test passed' : '${c.pass} tests passed',
  ),
  _ => null,
};

class FactRow extends StatelessWidget {
  const FactRow(this.icon, this.color, this.text, {super.key});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 21, color: color),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: bodyText)),
      ],
    ),
  );
}
