import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// The files a turn has touched so far, before the PC has its review.
class LiveChangesLine extends StatelessWidget {
  const LiveChangesLine({super.key, required this.files, this.onOpen});
  final int files;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    const bold = TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(Icons.edit_note, size: 20, color: muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.uiText(
                  '$files file diubah',
                  files == 1 ? '1 file changed' : '$files files changed',
                ),
                style: bold,
              ),
            ),
            if (onOpen != null) ...[
              Text(
                context.uiText('Tinjau', 'Review'),
                style: bold.copyWith(fontWeight: FontWeight.w600),
              ),
              Icon(Icons.chevron_right, size: 20, color: muted),
            ],
          ],
        ),
      ),
    );
  }
}

/// What a turn changed, under its answer in the chat: one quiet line. The
/// files themselves are a tap away.
class TurnChangesLine extends StatelessWidget {
  const TurnChangesLine({super.key, required this.turn});
  final ReviewTurn turn;

  Future<void> _open(BuildContext context, {required bool decide}) async {
    if (decide) {
      turn.feed.openChanges();
      return;
    }
    await context.router.push(TurnReviewRoute(turn: turn));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: turn,
    builder: (context, _) => BlocBuilder<AgentEditsCubit, AgentEditsState>(
      bloc: turn.feed.edits,
      builder: _line,
    ),
  );

  Widget _line(BuildContext context, AgentEditsState edits) {
    final scheme = Theme.of(context).colorScheme;
    final files = turn.files;
    final n = files.length + number(turn.data, 'others');
    final stand = edits.turns[turn.key];
    // Until the PC has said how the turn stands, it is like any new one.
    final settled = turn.feed.decides && stand != null && stand.waiting == 0;
    final kept = stand?.kept ?? 0, reverted = stand?.reverted ?? 0;
    final words = !settled || kept + reverted == 0
        ? context.uiText(
            '$n file diubah',
            n == 1 ? '1 file changed' : '$n files changed',
          )
        : reverted == 0
        ? context.uiText(
            '$kept file diterima',
            kept == 1 ? '1 file accepted' : '$kept files accepted',
          )
        : kept == 0
        ? context.uiText(
            '$reverted file dikembalikan',
            reverted == 1 ? '1 file reverted' : '$reverted files reverted',
          )
        : context.uiText(
            '$kept diterima, $reverted dikembalikan',
            '$kept accepted, $reverted reverted',
          );
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => unawaited(
        _open(
          context,
          decide: turn.feed.decides && (!settled || files.isEmpty),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(
              !settled
                  ? Icons.edit_note
                  : kept == 0 && reverted > 0
                  ? Icons.undo
                  : Icons.check,
              size: settled ? 18 : 20,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      words,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: settled ? FontWeight.w400 : FontWeight.w500,
                        color: settled
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  DiffCounts(
                    files.fold(0, (sum, f) => sum + number(f, 'add')),
                    files.fold(0, (sum, f) => sum + number(f, 'del')),
                    muted: settled,
                  ),
                ],
              ),
            ),
            if (!settled)
              Text(
                context.uiText('Tinjau', 'Review'),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
