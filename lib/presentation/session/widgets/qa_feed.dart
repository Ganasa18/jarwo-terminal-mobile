import 'dart:async';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';

class QaFeed extends ChangeNotifier {
  QaFeed(this.client, this.parent, VoidCallback changed) {
    addListener(changed);
    updates = client.qaUpdates.listen((r) {
      if (r.isEmpty) {
        refresh();
      } else if (merge(r)) {
        notifyListeners();
      }
    });
    connection = client.stream
        .map((s) => s.connected && s.capabilities.contains('qa_chat_v1'))
        .distinct()
        .listen((ready) {
          if (ready) refresh();
        });
    refresh();
  }
  final TerminalCubit client;
  final String parent;
  late final StreamSubscription<Json> updates;
  late final StreamSubscription<bool> connection;
  final runs = <String, Json>{};
  bool closed = false;
  Timer? retry;
  bool merge(Json r) {
    final id = text(r, 'id');
    if (id.isEmpty ||
        r['parent'] != parent ||
        number(r, 'version') <= number(runs[id] ?? {}, 'version')) {
      return false;
    }
    runs[id] = r;
    return true;
  }

  Future<void> refresh() async {
    retry?.cancel();
    if (!client.state.connected ||
        !client.state.capabilities.contains('qa_chat_v1')) {
      return;
    }
    try {
      final response = await client.request('qa_runs', {'id': parent});
      if (closed) return;
      var changed = false;
      for (final r in objects(response['items'])) {
        if (merge(r)) changed = true;
      }
      if (changed) notifyListeners();
    } catch (_) {
      if (!closed) retry = Timer(const Duration(seconds: 5), refresh);
    }
  }

  @override
  void dispose() {
    closed = true;
    retry?.cancel();
    connection.cancel();
    updates.cancel();
    super.dispose();
  }

  List<ChatItem> items(List<ChatItem> rows) => qaItems(rows, runs);
  Widget? card(ChatItem item, String cwd, ValueChanged<String> draft) {
    if (item is! _QaItem) return null;
    final id = item.id;
    return QaCard(
      run: runs[id]!,
      open: (context) async {
        final tester = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => _Detail(feed: this, id: id, cwd: cwd, draft: draft),
          ),
        );
        if (tester == true && context.mounted && !closed) {
          await Navigator.of(context).push(AppRoutes.session(id));
          if (!closed) client.attach(parent);
        }
      },
    );
  }
}

class _QaItem extends ChatItem {
  _QaItem(this.id)
    : super(ChatKind.tool, '', name: 'qa_uji', result: '[qa:$id]');
  final String id;
}

List<ChatItem> qaItems(List<ChatItem> rows, Map<String, Json> runs) {
  if (runs.isEmpty) return rows;
  final remaining = runs.keys.toSet();
  final out = <ChatItem>[];
  for (final row in rows) {
    if (row.kind != ChatKind.tool || !row.result.contains('[qa:')) {
      out.add(row);
      continue;
    }
    var matched = false;
    for (final m in RegExp(r'\[qa:([^\]]+)\]').allMatches(row.result)) {
      final id = m[1]!;
      if (!runs.containsKey(id)) continue;
      matched = true;
      if (remaining.remove(id)) out.add(_QaItem(id));
    }
    if (!matched) out.add(row);
  }
  // A run whose row is not among [rows] goes last while it is news. Later its
  // row is only further back than what was loaded.
  final since = DateTime.now().millisecondsSinceEpoch - 10 * 60 * 1000;
  bool news(String id) {
    final ended = number(runs[id]!, 'ended');
    return ended == 0 || ended > since;
  }

  return out..addAll(remaining.where(news).map(_QaItem.new));
}

String _status(BuildContext c, Json r) => switch (r['status']) {
  'starting' => c.uiText('Menyiapkan', 'Preparing'),
  'running' => c.uiText('Berjalan', 'Running'),
  'saving' => c.uiText('Menyimpan', 'Saving'),
  'cancelling' => c.uiText('Menghentikan', 'Stopping'),
  'cancelled' => c.uiText('Dibatalkan', 'Cancelled'),
  'passed' => c.uiText('Lulus', 'Passed'),
  'failed' => c.uiText('Gagal', 'Failed'),
  'blocked' => c.uiText('Terblokir', 'Blocked'),
  'interrupted' => c.uiText('Terputus', 'Interrupted'),
  _ => c.uiText('Status tidak diketahui', 'Unknown status'),
};

bool _active(Json r) =>
    number(r, 'ended') == 0 &&
    const {'starting', 'running', 'saving', 'cancelling'}.contains(r['status']);

class QaCard extends StatelessWidget {
  const QaCard({super.key, required this.run, required this.open});
  final Json run;
  final ValueChanged<BuildContext> open;
  @override
  Widget build(BuildContext context) {
    final live = _active(run);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.science_outlined, color: JarwoColors.qa),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.uiText('Uji mandiri', 'Standalone test'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (live)
                  const SizedBox.square(
                    dimension: 13,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _status(context, run),
                    style: TextStyle(
                      color: live
                          ? JarwoColors.busy
                          : run['status'] == 'passed'
                          ? JarwoColors.done
                          : JarwoColors.qa,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _Summary(run),
            FilledButton.icon(
              onPressed: () => open(context),
              icon: Icon(
                live ? Icons.visibility_outlined : Icons.fact_check_outlined,
                size: 18,
              ),
              label: Text(
                live
                    ? context.uiText('Pantau pengujian', 'Monitor test')
                    : context.uiText('Lihat hasil', 'View results'),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '🔒  ${context.uiText('Tanpa mengubah kode', 'No code changes')}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.run);
  final Json run;
  @override
  Widget build(BuildContext context) {
    final cases = objects(run['cases']);
    final current = cases.indexWhere((e) => e['status'] == 'pending');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text(run, 'title'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.account_tree_outlined, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                [
                  context.uiText('Perubahan lokal', 'Local changes'),
                  run['target'] == 'desktop' ? 'Desktop' : 'Web',
                ].join(' · '),
              ),
            ),
            if (!_active(run))
              Text(qaTime(number(run, 'ended') - number(run, 'started'))),
          ],
        ),
        const Divider(height: 24),
        for (final (i, e) in cases.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                switch (e['status']) {
                  'passed' => const Icon(
                    Icons.check_circle_outline,
                    color: JarwoColors.done,
                  ),
                  'failed' => const Icon(
                    Icons.highlight_off,
                    color: JarwoColors.qa,
                  ),
                  _ when i == current && run['status'] == 'running' =>
                    const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  _ => const Icon(
                    Icons.radio_button_unchecked,
                    color: JarwoColors.accent,
                  ),
                },
                const SizedBox(width: 10),
                Expanded(child: Text(text(e, 'label'))),
              ],
            ),
          ),
        if (text(run, 'reason').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(text(run, 'reason')),
          ),
      ],
    );
  }
}

class _Detail extends StatefulWidget {
  const _Detail({
    required this.feed,
    required this.id,
    required this.cwd,
    required this.draft,
  });
  final QaFeed feed;
  final String id, cwd;
  final ValueChanged<String> draft;
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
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
      final live = _active(run);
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
              Text(_status(context, run)),
              const SizedBox(height: 6),
              _Summary(run),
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
                          style: const TextStyle(color: JarwoColors.done),
                        ),
                        Text(
                          '$actual · ${text(e, 'actual')}',
                          style: TextStyle(
                            color: e['status'] == 'failed'
                                ? JarwoColors.qa
                                : JarwoColors.done,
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
              if (!live && failures.isNotEmpty)
                FilledButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: Text(
                    context.uiText(
                      'Kirim temuan ke chat',
                      'Send findings to chat',
                    ),
                  ),
                  onPressed: () {
                    widget.draft(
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
                    Navigator.pop(context);
                  },
                ),
              if (run['tester'] == true)
                TextButton.icon(
                  icon: const Icon(Icons.terminal),
                  label: Text(
                    context.uiText('Buka sesi penguji', 'Open tester session'),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                ),
            ],
          ),
        ),
      );
    },
  );
}
