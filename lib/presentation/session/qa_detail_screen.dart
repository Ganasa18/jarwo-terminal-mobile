import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

@RoutePage()
class QaDetailScreen extends StatefulWidget {
  const QaDetailScreen({
    super.key,
    required this.feed,
    required this.id,
    required this.cwd,
    required this.draft,
  });
  final QaFeed feed;
  final String id, cwd;

  /// Null: the chat that asked for this test is gone.
  final ValueChanged<String>? draft;
  @override
  State<QaDetailScreen> createState() => _QaDetailScreenState();
}

class _QaDetailScreenState extends State<QaDetailScreen> {
  bool stopping = false;
  Future<void> cancel() async {
    setState(() => stopping = true);
    try {
      await widget.feed.client.request('qa_cancel', {
        'id': widget.feed.parent,
        'run': widget.id,
      });
      await widget.feed.refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.uiText('Gagal menghentikan uji', 'Could not stop test'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => stopping = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.feed,
    builder: (context, _) {
      final run = widget.feed.runs[widget.id]!;
      final live = qaActive(run);
      final results = objects(
        run['cases'],
      ).where((e) => e['status'] != 'pending').toList();
      final failures = results.where((e) => e['status'] == 'failed').toList();
      final expected = context.uiText('Seharusnya', 'Expected');
      final actual = context.uiText('Aktual', 'Actual');
      final workspace = widget.cwd.split(RegExp(r'[/\\]')).last;
      return Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                live
                    ? context.uiText('Uji mandiri', 'Standalone test')
                    : context.uiText('Hasil uji mandiri', 'Test results'),
              ),
              StreamBuilder(
                stream: widget.feed.client.stream,
                initialData: widget.feed.client.state,
                builder: (c, s) => Text(
                  [
                    workspace,
                    s.data!.connected
                        ? c.uiText('Terhubung', 'Connected')
                        : c.uiText('Terputus', 'Offline'),
                  ].join(' · '),
                  style: Theme.of(c).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(qaStatus(context, run)),
              const SizedBox(height: 6),
              QaSummary(run),
              if ((live && run['status'] == 'running') ||
                  (number(run, 'ended') > 0 && run['video'] == true)) ...[
                Text(
                  live
                      ? context.uiText('Layar terakhir', 'Latest screen')
                      : failures.isEmpty
                      ? context.uiText('Rekaman', 'Recording')
                      : context.uiText('Bukti kegagalan', 'Failure evidence'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                QaMedia(
                  key: ValueKey(live),
                  live: live,
                  times: live
                      ? const []
                      : failures
                            .map((e) => e['at_ms'])
                            .whereType<int>()
                            .where((ms) => ms >= 0)
                            .toList(),
                  fetch: (offset) => widget.feed.client.request('qa_media', {
                    'id': widget.feed.parent,
                    'run': widget.id,
                    'kind': live ? 'screen' : 'video',
                    'offset': offset,
                  }),
                ),
              ],
              for (final e in results)
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          text(e, 'label'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (text(e, 'note').isNotEmpty) Text(text(e, 'note')),
                        const SizedBox(height: 8),
                        Text(
                          '$expected · ${text(e, 'expected')}',
                          style: const TextStyle(color: AppColors.done),
                        ),
                        Text(
                          '$actual · ${text(e, 'actual')}',
                          style: TextStyle(
                            color: e['status'] == 'failed'
                                ? AppColors.qa
                                : AppColors.done,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (['starting', 'running'].contains(run['status']))
                OutlinedButton(
                  onPressed: stopping ? null : cancel,
                  child: Text(
                    context.uiText('Hentikan pengujian', 'Stop test'),
                  ),
                ),
              if (!live && failures.isNotEmpty && widget.draft != null)
                FilledButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: Text(
                    context.uiText(
                      'Kirim temuan ke chat',
                      'Send findings to chat',
                    ),
                  ),
                  onPressed: () {
                    widget.draft?.call(
                      [
                        '${context.uiText('Temuan uji mandiri', 'Test findings')} · ${text(run, 'title')}',
                        for (final e in failures) ...[
                          text(e, 'label'),
                          '$expected · ${text(e, 'expected')}',
                          '$actual · ${text(e, 'actual')}',
                          text(e, 'note'),
                        ],
                      ].join('\n'),
                    );
                    context.router.pop();
                  },
                ),
              if (run['tester'] == true)
                TextButton.icon(
                  icon: const Icon(Icons.terminal),
                  label: Text(
                    context.uiText('Buka sesi penguji', 'Open tester session'),
                  ),
                  onPressed: () => context.router.pop(true),
                ),
            ],
          ),
        ),
      );
    },
  );
}
