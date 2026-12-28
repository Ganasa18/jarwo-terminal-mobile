import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_edit.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_part.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';

/// Every file the session's agent changed, each to accept or to put back,
/// also per part and all at once. The edits are on the PC already.
class AgentEditsView extends StatelessWidget {
  const AgentEditsView({
    super.key,
    required this.edits,
    required this.busy,
    required this.top,
    required this.onAllChanges,
    this.onAsk,
  });
  final AgentEditsCubit edits;

  /// The agent works or asks: nothing is put back meanwhile.
  final bool busy;

  /// Scrolls away with the list.
  final Widget top;

  /// To what Git sees.
  final VoidCallback onAllChanges;

  /// Puts a request about a file into the chat's message box.
  final ValueChanged<String>? onAsk;

  Future<void> _decide(
    BuildContext context,
    EditAction action, {
    AgentEdit? file,
    int? part,
    String? stamp,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final losesEdits = action == EditAction.revert && (file?.changed ?? false);
    if (action == EditAction.revert && (file == null || losesEdits)) {
      final sure = await _confirm(context, file);
      if (!sure || !context.mounted) return;
    }
    final outcome = await edits.decide(
      action,
      file: file,
      part: part,
      stamp: stamp,
      force: losesEdits,
    );
    if (!context.mounted) return;
    final message = outcome.problem.isNotEmpty
        ? _problem(context, outcome.problem)
        : outcome.left > 0
        ? context.uiText(
            '${outcome.left} file tidak dikembalikan karena berubah lagi. Periksa satu per satu.',
            outcome.left == 1
                ? '1 file was not reverted because it changed again. Check it.'
                : '${outcome.left} files were not reverted because they changed again. Check them one by one.',
          )
        : '';
    if (message.isEmpty) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm(BuildContext context, AgentEdit? file) async {
    final n = edits.state.waiting.length;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          file == null
              ? context.uiText(
                  'Kembalikan $n file?',
                  n == 1 ? 'Revert 1 file?' : 'Revert $n files?',
                )
              : context.uiText(
                  'Kembalikan ${_name(file.path)}?',
                  'Revert ${_name(file.path)}?',
                ),
        ),
        content: Text(
          file == null
              ? context.uiText(
                  'Isi file di PC kembali seperti sebelum diubah agen.',
                  'The files on your PC go back to how they were before the agent changed them.',
                )
              : context.uiText(
                  'File ini berubah lagi setelah agen selesai. Editan barumu ikut hilang.',
                  'This file changed again after the agent finished. Your newer edits go too.',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.uiText('Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.uiText('Kembalikan', 'Revert')),
          ),
        ],
      ),
    );
    return sure ?? false;
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AgentEditsCubit, AgentEditsState>(
        bloc: edits,
        builder: (context, state) {
          final waiting = state.waiting;
          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => edits.load(code: true),
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: state.files.length + 2,
                    itemBuilder: (context, i) => i == 0
                        ? _Head(top: top, state: state, busy: busy)
                        : i <= state.files.length
                        ? _file(context, state, state.files[i - 1])
                        : _end(context, state),
                  ),
                ),
              ),
              if (waiting.isNotEmpty && !state.locked) _all(context, state),
            ],
          );
        },
      );

  Widget _file(BuildContext context, AgentEditsState state, AgentEdit file) {
    final canDecide = !state.locked && !file.running;
    return _FileBlock(
      key: ValueKey(file.key),
      file: file,
      diff: state.diffs[file.key],
      open: state.open.contains(file.key),
      onToggle: () => unawaited(edits.toggle(file)),
      onRetry: () => unawaited(edits.retry()),
      onAsk: onAsk == null ? null : () => onAsk!(file.path),
      onKeep: !canDecide || state.deciding
          ? null
          : () => unawaited(_decide(context, EditAction.keep, file: file)),
      onRevert: !canDecide || !file.canRevert || state.deciding || busy
          ? null
          : (part, stamp) => unawaited(
              _decide(
                context,
                EditAction.revert,
                file: file,
                part: part,
                stamp: stamp,
              ),
            ),
      onUndo: !canDecide || state.deciding || (busy && file.canRevert)
          ? null
          : () => unawaited(_decide(context, EditAction.undo, file: file)),
      decides: canDecide,
    );
  }

  Widget _end(BuildContext context, AgentEditsState state) {
    if (state.others == 0) return const SizedBox(height: 12);
    final n = state.others;
    return InkWell(
      onTap: onAllChanges,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.uiText(
                  '$n file lain juga berubah, lewat perintah atau diedit sendiri.',
                  n == 1
                      ? '1 more file changed, by a command or by hand.'
                      : '$n more files changed, by a command or by hand.',
                ),
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _all(BuildContext context, AgentEditsState state) {
    final some =
        state.decided > 0 || state.files.any((f) => f.touched && f.waiting);
    final canRevert =
        !busy && !state.deciding && state.waiting.any((f) => f.canRevert);
    const tight = EdgeInsets.symmetric(horizontal: 8);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(padding: tight),
              onPressed: canRevert
                  ? () => unawaited(_decide(context, EditAction.revert))
                  : null,
              child: _Fit(
                some
                    ? context.uiText('Kembalikan sisanya', 'Revert the rest')
                    : context.uiText('Kembalikan semua', 'Revert all'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(padding: tight),
              onPressed: state.deciding
                  ? null
                  : () => unawaited(_decide(context, EditAction.keep)),
              child: _Fit(
                some
                    ? context.uiText('Terima sisanya', 'Accept the rest')
                    : context.uiText('Terima semua', 'Accept all'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _name(String path) => path.split('/').last;

String _problem(BuildContext context, String code) => switch (code) {
  'busy' => context.uiText(
    'Agen masih bekerja. Kembalikan setelah selesai.',
    'The agent is still working. Revert when it is done.',
  ),
  'changed' => context.uiText(
    'File ini berubah lagi. Periksa dulu editannya.',
    'This file changed again. Check the edits first.',
  ),
  'expired' => context.uiText(
    'Perubahan ini sudah diperbarui. Periksa lagi.',
    'This change was updated. Check it again.',
  ),
  'locked' => context.uiText(
    'Perubahan ini diputuskan di papan Kanban.',
    'This change is decided on the Kanban board.',
  ),
  'write' => context.uiText(
    'File tidak bisa ditulis. Mungkin sedang dibuka program lain di PC.',
    'The file could not be written. Another program on the PC may have it open.',
  ),
  _ => uiErrorText(context, StateError(code)),
};

/// A button's words on one line, smaller when they need it.
class _Fit extends StatelessWidget {
  const _Fit(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, softWrap: false),
  );
}

class _Head extends StatelessWidget {
  const _Head({required this.top, required this.state, required this.busy});
  final Widget top;
  final AgentEditsState state;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final waiting = state.waiting;
    final counted = waiting.isEmpty ? state.files : waiting;
    final n = waiting.length, total = n + state.decided;
    final running = state.files.where((f) => f.running).length;
    final title = state.locked
        ? context.uiText(
            '$n file diubah agen',
            n == 1
                ? '1 file changed by the agent'
                : '$n files changed by the agent',
          )
        : n > 0 && state.decided > 0
        ? context.uiText(
            '${state.decided} dari $total file sudah diputuskan',
            '${state.decided} of $total files decided',
          )
        : n > 0
        ? context.uiText(
            '$n file menunggu keputusanmu',
            n == 1
                ? '1 file waits for your decision'
                : '$n files wait for your decision',
          )
        : running > 0
        ? context.uiText(
            '$running file sedang diubah',
            running == 1
                ? '1 file being changed'
                : '$running files being changed',
          )
        : context.uiText('Semua sudah diputuskan', 'Everything is decided');
    final note = state.locked
        ? context.uiText(
            'Dikerjakan untuk kartu Kanban. Keputusannya di papan.',
            'Made for a Kanban card. Decide on the board.',
          )
        : busy
        ? context.uiText(
            'Agen masih bekerja. Kembalikan setelah selesai.',
            'The agent is still working. Revert when it is done.',
          )
        : context.uiText(
            'Sudah diterapkan. Kembalikan yang tidak kamu mau.',
            'Already applied. Revert what you don’t want.',
          );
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
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (state.decided == 0) ...[
                  const SizedBox(width: 10),
                  DiffCounts(
                    counted.fold(0, (sum, f) => sum + f.added),
                    counted.fold(0, (sum, f) => sum + f.removed),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              note,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _FileBlock extends StatefulWidget {
  const _FileBlock({
    super.key,
    required this.file,
    required this.diff,
    required this.open,
    required this.decides,
    required this.onToggle,
    required this.onRetry,
    required this.onAsk,
    required this.onKeep,
    required this.onRevert,
    required this.onUndo,
  });
  final AgentEdit file;
  final EditDiff? diff;
  final bool open, decides;
  final VoidCallback onToggle, onRetry;
  final VoidCallback? onAsk, onKeep, onUndo;

  /// One part of it, or the whole file.
  final void Function(int? part, String? stamp)? onRevert;

  @override
  State<_FileBlock> createState() => _FileBlockState();
}

class _FileBlockState extends State<_FileBlock> {
  bool _newer = false;

  @override
  Widget build(BuildContext context) {
    final file = widget.file;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _head(context),
          if (widget.open) ...[
            if (file.changed) _warning(context),
            ..._code(context),
            if (widget.decides && file.waiting) _actions(context),
          ],
        ],
      ),
    );
  }

  Widget _head(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final file = widget.file;
    final cut = file.path.lastIndexOf('/');
    final decided = file.decision != EditDecision.waiting;
    final kept = file.decision == EditDecision.kept;
    final where = file.running
        ? context.uiText('sedang dikerjakan', 'in progress')
        : file.outside
        ? context.uiText('di luar folder sesi', 'outside the session’s folder')
        : switch (file.state) {
            'new' => context.uiText('file baru', 'new file'),
            'gone' => context.uiText('file dihapus', 'file deleted'),
            _ =>
              cut < 0
                  ? context.uiText('Akar proyek', 'Project root')
                  : file.path.substring(0, cut),
          };
    return Semantics(
      expanded: widget.open,
      child: InkWell(
        onTap: widget.onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: [
              const SizedBox(width: 10),
              Icon(
                widget.open ? Icons.expand_more : Icons.chevron_right,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.path.substring(cut + 1),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: decided ? scheme.onSurfaceVariant : null,
                        ),
                      ),
                      Text(
                        where,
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
              ),
              const SizedBox(width: 8),
              if (decided) ...[
                Icon(
                  kept ? Icons.check : Icons.undo,
                  size: 17,
                  color: kept
                      ? DiffInk.added(context)
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Text(
                  kept
                      ? context.uiText('Diterima', 'Accepted')
                      : context.uiText('Dikembalikan', 'Reverted'),
                  style: TextStyle(
                    fontSize: 13,
                    color: kept
                        ? DiffInk.added(context)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ] else
                DiffCounts(file.added, file.removed),
              if (widget.decides && (decided || file.touched))
                TextButton(
                  onPressed: widget.onUndo,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: scheme.onSurface,
                  ),
                  child: Text(
                    context.uiText('Batalkan', 'Undo'),
                    style: const TextStyle(fontSize: 13),
                  ),
                )
              else
                const SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _warning(BuildContext context) {
    final ask = DiffInk.warning(context);
    final newer = widget.diff?.newer ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: ask.withValues(alpha: .1),
          padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
          child: Row(
            children: [
              Icon(Icons.warning_amber, size: 18, color: ask),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.uiText(
                    'File ini berubah lagi setelah agen selesai. Mengembalikannya juga menghapus editan barumu.',
                    'This file changed again after the agent finished. Reverting it also removes your newer edits.',
                  ),
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
              if (newer.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _newer = !_newer),
                  child: Text(
                    _newer
                        ? context.uiText('Tutup', 'Hide')
                        : context.uiText('Lihat', 'Show'),
                  ),
                )
              else
                const SizedBox(width: 12),
            ],
          ),
        ),
        if (_newer)
          for (final hunk in newer)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DiffPart(hunk: hunk, path: widget.file.path),
            ),
        if (_newer)
          DiffNote(
            context.uiText('Perubahan dari agen:', 'The agent’s changes:'),
          ),
      ],
    );
  }

  List<Widget> _code(BuildContext context) {
    final diff = widget.diff, file = widget.file;
    if (diff == null || (diff.loading && diff.hunks.isEmpty)) {
      return const [
        Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (diff.error != null) {
      return [
        DiffNote(uiErrorText(context, diff.error!)),
        TextButton(
          onPressed: widget.onRetry,
          child: Text(context.uiText('Coba lagi', 'Try again')),
        ),
      ];
    }
    final onePart = diff.hunks.length < 2;
    return [
      for (final (i, hunk) in diff.hunks.indexed)
        DiffPart(
          key: ValueKey('${diff.stamp}#$i'),
          hunk: hunk,
          path: file.path,
          header: !onePart || file.state != 'new',
          onUndo:
              onePart || !diff.parts || diff.loading || widget.onRevert == null
              ? null
              : () => widget.onRevert!(i, diff.stamp),
        ),
      if (diff.hidden)
        DiffNote(
          context.uiText(
            'Isi file ini tidak ditampilkan karena bisa berisi rahasia.',
            'This file’s content is not shown because it may hold secrets.',
          ),
        )
      else if (diff.hunks.isEmpty)
        DiffNote(context.uiText('File kosong.', 'Empty file.')),
      if (diff.truncated)
        DiffNote(
          context.uiText(
            'Diff terlalu besar; hanya sebagian ditampilkan. Tinjau lengkap di PC.',
            'Showing part of the diff. Review the full diff on the PC.',
          ),
        ),
    ];
  }

  Widget _actions(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final green = DiffInk.added(context);
    Widget button(String label, VoidCallback? onTap, {bool accept = false}) =>
        Expanded(
          child: OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              foregroundColor: accept ? green : scheme.onSurface,
              side: BorderSide(
                color: accept && onTap != null
                    ? green.withValues(alpha: .55)
                    : scheme.outlineVariant,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _Fit(label),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Row(
        children: [
          if (widget.onAsk != null) ...[
            button(context.uiText('Minta ubah', 'Ask to edit'), widget.onAsk),
            const SizedBox(width: 8),
          ],
          if (widget.file.canRevert) ...[
            button(
              context.uiText('Kembalikan', 'Revert'),
              widget.onRevert == null
                  ? null
                  : () => widget.onRevert!(null, null),
            ),
            const SizedBox(width: 8),
          ],
          button(
            context.uiText('Terima', 'Accept'),
            widget.onKeep,
            accept: true,
          ),
        ],
      ),
    );
  }
}
