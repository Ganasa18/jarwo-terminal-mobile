import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/feature_test.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// What runs now, each in a card, then the results, newest first.
class TestList extends StatelessWidget {
  const TestList({
    super.key,
    required this.feed,
    required this.onRun,
    required this.onChatTest,
    required this.onCard,
  });
  final TestFeed feed;
  final ValueChanged<FeatureTest> onRun;
  final ValueChanged<Json> onChatTest;
  final void Function(String blueprint, String id) onCard;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final live = <Widget>[];
    final results = <(int, Widget)>[];
    for (final r in feed.runs.values) {
      if (r.live || r.waiting) {
        live.add(_LiveRun(feed: feed, run: r, onTap: () => onRun(r)));
      } else {
        results.add(_ofRun(context, r));
      }
    }
    for (final r in feed.chat) {
      if (qaActive(r)) {
        final total = objects(r['cases']).length;
        final done = total - _count(r, 'pending');
        live.add(
          _Live(
            title: text(r, 'title'),
            progress: total == 0 ? 0 : done / total,
            detail: _doneOf(l, done, total),
            onTap: () => onChatTest(r),
          ),
        );
      } else {
        results.add(_ofChat(context, r));
      }
    }
    for (final j in feed.cards) {
      final c = PipelineCard.fromJson(j);
      void open() => onCard(text(j, 'blueprint'), c.id);
      if (c.inQa) {
        live.add(
          _Live(
            title: c.title,
            detail: c.tester.isEmpty
                ? l.text('Menunggu giliran diuji', 'Waiting to be tested')
                : l.text('Sedang diuji di VM', 'Being tested in a VM'),
            onTap: open,
          ),
        );
      } else {
        results.add(_ofCard(context, c, open));
      }
    }
    results.sort((a, b) => b.$1.compareTo(a.$1));
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final (i, card) in live.indexed)
          Padding(
            padding: EdgeInsets.only(top: i > 0 ? 12 : 0),
            child: card,
          ),
        if (results.isNotEmpty)
          SectionTitle(
            l.text('Hasil uji', 'Test results'),
            top: live.isEmpty ? 4 : 24,
          ),
        for (final (_, row) in results) row,
      ],
    );
  }

  (int, Widget) _ofRun(BuildContext context, FeatureTest r) {
    final at = r.ended > 0 ? r.ended : r.started;
    return (
      at,
      _Result(
        thumb: r.poster.isEmpty ? null : TestShot.file(feed, r.id, r.poster),
        title: r.title,
        verdict: _verdict(r, context.interfaceLanguage),
        passed: switch (r.state) {
          'lulus' => true,
          'gagal' => false,
          _ => null,
        },
        at: at,
        onTap: () => onRun(r),
      ),
    );
  }

  (int, Widget) _ofChat(BuildContext context, Json r) {
    final at = number(r, 'ended') > 0
        ? number(r, 'ended')
        : number(r, 'started');
    return (
      at,
      _Result(
        title: text(r, 'title'),
        verdict: _counted(
          context.interfaceLanguage,
          passed: _count(r, 'passed'),
          failed: _count(r, 'failed'),
          total: objects(r['cases']).length,
          otherwise: qaStatus(context, r),
        ),
        passed: switch (r['status']) {
          'passed' => true,
          'failed' => false,
          _ => null,
        },
        at: at,
        onTap: () => onChatTest(r),
      ),
    );
  }

  (int, Widget) _ofCard(
    BuildContext context,
    PipelineCard c,
    VoidCallback open,
  ) {
    final l = context.interfaceLanguage;
    final at = _recorded(c);
    final passed = c.status == 'selesai'
        ? true
        : c.qaFailed
        ? false
        : null;
    return (
      at,
      _Result(
        title: c.title,
        verdict: switch (passed) {
          true => l.text('Lulus', 'Passed'),
          false => l.text(
            'Gagal, dikembalikan ke agen',
            'Failed, sent back to the agent',
          ),
          null => l.text('Sudah diuji', 'Tested'),
        },
        passed: passed,
        at: at,
        onTap: open,
      ),
    );
  }
}

int _count(Json run, String status) =>
    objects(run['cases']).where((c) => c['status'] == status).length;

/// The last recording's name ends with when it was made.
int _recorded(PipelineCard c) {
  final last = c.recordings.lastOrNull ?? '';
  final at = RegExp(r'-(\d{12,14})\.mp4$').firstMatch(last)?.group(1);
  return at == null ? c.updated : int.parse(at);
}

String _doneOf(InterfaceLanguage l, int done, int total) =>
    l.text('$done dari $total uji selesai', '$done of $total tests done');

String _counted(
  InterfaceLanguage l, {
  required int passed,
  required int failed,
  required int total,
  required String otherwise,
}) => failed > 0
    ? l.text('$failed dari $total gagal', '$failed of $total failed')
    : total > 0 && passed == total
    ? l.text('$passed lulus', '$passed passed')
    : otherwise;

String _verdict(FeatureTest r, InterfaceLanguage l) {
  final word = r.word(l);
  final said = '${word[0].toUpperCase()}${word.substring(1)}';
  final otherwise = r.total == 0
      ? said
      : [
          said,
          l.text(
            '${r.passed} dari ${r.total} lulus',
            '${r.passed} of ${r.total} passed',
          ),
        ].join(' · ');
  // A script can pass every check and still end with an error.
  return r.state == 'lulus' || r.failed > 0
      ? _counted(
          l,
          passed: r.passed,
          failed: r.failed,
          total: r.total,
          otherwise: otherwise,
        )
      : otherwise;
}

class _LiveRun extends StatelessWidget {
  const _LiveRun({required this.feed, required this.run, required this.onTap});
  final TestFeed feed;
  final FeatureTest run;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final r = run;
    final state = _doneOf(l, r.done, r.total);
    return _Live(
      title: r.title,
      progress: r.waiting || r.total == 0 ? null : r.done / r.total,
      detail: r.waiting
          ? l.text(
              'Menunggu agen menjalankannya',
              'Waiting for the agent to run it',
            )
          : r.paused
          ? '${l.text('Dijeda', 'Paused')} · $state'
          : state,
      onTap: r.waiting ? null : onTap,
      picture: _picture(),
    );
  }

  /// Up to four workers, two beside each other; one alone in its row takes
  /// the whole width.
  Widget? _picture() {
    final screens = feed.screens(run.id).take(4).toList();
    if (screens.isEmpty) {
      return run.poster.isEmpty
          ? null
          : AspectRatio(
              aspectRatio: 1.6,
              child: TestShot.file(feed, run.id, run.poster),
            );
    }
    return Column(
      children: [
        for (var i = 0; i < screens.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i > 0 ? 1 : 0),
            child: Row(
              children: [
                for (var j = i; j < i + 2 && j < screens.length; j++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: j > i ? 1 : 0),
                      child: AspectRatio(
                        aspectRatio: i + 1 < screens.length
                            ? 1.5
                            : i == 0
                            ? 1.6
                            : 3,
                        child: _tile(screens[j]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _tile(TestScreen screen) => Stack(
    fit: StackFit.expand,
    children: [
      TestShot(feed, run.id, screen),
      Align(
        alignment: Alignment.bottomLeft,
        child: Container(
          width: double.infinity,
          color: const Color(0xcc101014),
          padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
          child: Text(
            screen.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    ],
  );
}

class _Live extends StatelessWidget {
  const _Live({
    required this.title,
    required this.detail,
    required this.onTap,
    this.picture,
    this.progress,
  });
  final String title, detail;
  final Widget? picture;
  final double? progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => BoxCard(
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?picture,
          if (progress != null) ThinProgress(progress!),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: rowTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(detail, style: rowDetail(context)),
                    ],
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    onPressed: onTap,
                    child: Text(context.uiText('Pantau', 'Watch')),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Result extends StatelessWidget {
  const _Result({
    required this.title,
    required this.verdict,
    required this.passed,
    required this.at,
    required this.onTap,
    this.thumb,
  });
  final Widget? thumb;
  final String title, verdict;

  /// Null: it neither passed nor failed.
  final bool? passed;
  final int at;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PlainRow(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      leading: Container(
        width: 76,
        height: 50,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(8),
        ),
        child:
            thumb ??
            Icon(
              Icons.science_outlined,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
      ),
      title: title,
      state: verdict,
      stateColor: switch (passed) {
        true => AppColors.ink(context, AppColors.done),
        false => AppColors.ink(context, AppColors.qa),
        null => scheme.onSurfaceVariant,
      },
      trailing: Text(whenText(context, at), style: rowDetail(context)),
      onTap: onTap,
    );
  }
}
