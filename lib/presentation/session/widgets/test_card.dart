
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/feature_test.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

class TestCard extends StatelessWidget {
  const TestCard({
    super.key,
    required this.feed,
    required this.run,
    required this.open,
  });
  final TestFeed feed;
  final FeatureTest run;
  final ValueChanged<BuildContext> open;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = context.interfaceLanguage;
    final now = DateTime.now();
    final screens = feed.screens(run.id).take(4).toList();
    final time = duration(run.seconds(now), l);
    final total = run.steps.length;
    final about = run.waiting
        ? l.text(
            'Menunggu agen menjalankannya',
            'Waiting for the agent to run it',
          )
        : run.live
        ? [
            if (run.paused) run.word(l),
            l.text(
              '${run.done} dari $total selesai',
              '${run.done} of $total done',
            ),
            time,
          ].join(' · ')
        : [
            run.word(l),
            l.text(
              '${run.passed} dari $total lulus',
              '${run.passed} of $total passed',
            ),
            time,
          ].join(' · ');
    final color = run.live
        ? AppColors.busy
        : run.state == 'lulus'
        ? AppColors.done
        : run.waiting
        ? scheme.outline
        : AppColors.qa;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (run.live)
            for (var i = 0; i < screens.length; i += 2)
              Row(
                children: [
                  for (var j = i; j < i + 2 && j < screens.length; j++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: j == i && j + 1 < screens.length ? 1 : 0,
                          bottom: 1,
                        ),
                        child: AspectRatio(
                          aspectRatio: i > 0 && i + 1 == screens.length
                              ? 3.2
                              : 1.6,
                          child: TestShot(feed, run.id, screens[j]),
                        ),
                      ),
                    ),
                ],
              )
          else if (run.poster.isNotEmpty)
            AspectRatio(
              aspectRatio: 1.6,
              child: TestShot.file(feed, run.id, run.poster),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Text(
              run.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(
              children: [
                TestDot(color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    about,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: dimStyle(context),
                  ),
                ),
              ],
            ),
          ),
          if (!run.waiting)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: FilledButton(
                onPressed: () => open(context),
                child: Text(
                  run.live
                      ? l.text('Pantau', 'Watch')
                      : l.text('Lihat hasil', 'View results'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

TextStyle dimStyle(BuildContext context) => TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w400,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);

class TestDot extends StatelessWidget {
  const TestDot(this.color, {super.key});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A worker's screen. The last picture stays until the next one is here.
class TestShot extends StatefulWidget {
  TestShot(this.feed, this.run, TestScreen screen, {this.fit = BoxFit.cover})
    : file = screen.file,
      super(key: ValueKey('$run/w${screen.worker}'));
  TestShot.file(this.feed, this.run, this.file, {this.fit = BoxFit.cover})
    : super(key: ValueKey('$run/$file'));

  final TestFeed feed;
  final String run, file;
  final BoxFit fit;
  @override
  State<TestShot> createState() => _TestShotState();
}

class _TestShotState extends State<TestShot> {
  MemoryImage? _last;

  @override
  Widget build(BuildContext context) {
    _last = widget.feed.shot(widget.run, widget.file)?.$1 ?? _last;
    final image = _last;
    if (image == null) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const SizedBox.expand(),
      );
    }
    return Image(
      image: image,
      fit: widget.fit,
      alignment: widget.fit == BoxFit.cover
          ? Alignment.topCenter
          : Alignment.center,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => const SizedBox.expand(),
    );
  }
}
