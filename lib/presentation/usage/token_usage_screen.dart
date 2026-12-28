import 'dart:math';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';

/// Tokens one model used through one CLI, as Buddy sums them from the logs
/// on the PC (Buddy `tokens`).
class ModelUsage {
  ModelUsage.fromJson(Json j)
    : model = text(j, 'model'),
      cli = text(j, 'cli'),
      provider = text(j, 'provider'),
      tokens = number(j, 'tokens'),
      input = number(j, 'input'),
      output = number(j, 'output'),
      cacheRead = number(j, 'cache_read'),
      cacheWrite = number(j, 'cache_write'),
      requests = number(j, 'requests'),
      cost = (j['cost'] as num?)?.toDouble() ?? 0,
      daily = _ints(j['daily']);

  final String model, cli, provider;
  final int tokens, input, output, cacheRead, cacheWrite, requests;
  final double cost;
  final List<int> daily;
}

class TokenReport {
  TokenReport.fromJson(Json j)
    : days = number(j, 'days'),
      tokens = number(j, 'tokens'),
      requests = number(j, 'requests'),
      daily = _ints(j['daily']),
      models = [for (final m in objects(j['models'])) ModelUsage.fromJson(m)];

  final int days, tokens, requests;
  final List<int> daily;
  final List<ModelUsage> models;
}

List<int> _ints(Object? value) => value is List
    ? [for (final v in value) v is num ? v.toInt() : 0]
    : const [];

Future<TokenReport> fetchTokens(TerminalCubit client, int days) async =>
    TokenReport.fromJson(
      await client.request('tokens', {
        'days': days,
      }, const Duration(minutes: 1)),
    );

/// 1234 → "1,2 rb", 155600000 → "155,6 jt", 1081654508 → "1,08 M".
String formatTokens(int n, {bool english = false}) {
  String one(double v, int digits) {
    final value = v.toStringAsFixed(digits);
    return english ? value : value.replaceAll('.', ',');
  }

  if (n < 1000) return '$n';
  if (n < 1000000) {
    return '${one(n / 1e3, n < 1e4 ? 1 : 0)} ${english ? 'K' : 'rb'}';
  }
  if (n < 1000000000) return '${one(n / 1e6, 1)} ${english ? 'M' : 'jt'}';
  return '${one(n / 1e9, 2)} ${english ? 'B' : 'M'}';
}

String _tokenValue(BuildContext context, int n) => formatTokens(
  n,
  english: context.interfaceLanguage == InterfaceLanguage.english,
);

String _tokenCount(BuildContext context, int n) {
  final value = _tokenValue(context, n);
  return context.uiText('$value token', n == 1 ? '1 token' : '$value tokens');
}

String _requestCount(BuildContext context, int n) =>
    context.uiText('$n permintaan', n == 1 ? '1 request' : '$n requests');

String cliName(String cli) => switch (cli) {
  'claude' => 'Claude Code',
  'codex' => 'Codex',
  'pi' => 'Pi',
  'opencode' => 'OpenCode',
  _ => cli,
};

const _palette = [
  Color(0xff7fb08a),
  Color(0xff8799ab),
  Color(0xffc9a35a),
  Color(0xffd97757),
  Color(0xff7b93f5),
  Color(0xffb07fb0),
  Color(0xff5fb3b3),
];

Color modelColor(int index) => _palette[index % _palette.length];

/// The last 30 days in the PC sheet: the total, a bar split by model, and
/// a link to the page.
class TokenSummary extends StatefulWidget {
  const TokenSummary(this.client, {super.key});

  final TerminalCubit client;

  @override
  State<TokenSummary> createState() => _TokenSummaryState();
}

class _TokenSummaryState extends State<TokenSummary> {
  late Future<TokenReport> _report = fetchTokens(widget.client, 30);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<TokenReport>(
      future: _report,
      builder: (context, snap) {
        final report = snap.data;
        Widget body;
        if (snap.hasError) {
          body = Row(
            children: [
              Expanded(
                child: Text(
                  context.uiText(
                    'Data token tidak bisa dibaca.',
                    'Could not load token usage.',
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _report = fetchTokens(widget.client, 30)),
                child: Text(context.uiText('Coba lagi', 'Try again')),
              ),
            ],
          );
        } else if (report == null) {
          body = const LinearProgressIndicator(minHeight: 2);
        } else if (report.tokens == 0) {
          body = Text(
            context.uiText(
              'Belum ada token tercatat 30 hari terakhir.',
              'No tokens recorded in the last 30 days.',
            ),
          );
        } else {
          final top = report.models.take(4).toList();
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _tokenValue(context, report.tokens),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${_requestCount(context, report.requests)} · '
                '${context.uiText('${report.models.length} model', report.models.length == 1 ? '1 model' : '${report.models.length} models')}',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              _ShareBar(report),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < top.length; i++)
                    _Legend(
                      modelColor(i),
                      '${top[i].model} '
                      '${(top[i].tokens * 100 / report.tokens).round()}%',
                    ),
                ],
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: body,
            ),
            TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push<void>(AppRoutes.usage(widget.client)),
              child: Text(
                context.uiText('Lihat per model ›', 'View by model ›'),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ShareBar extends StatelessWidget {
  const _ShareBar(this.report);

  final TokenReport report;

  @override
  Widget build(BuildContext context) {
    final top = report.models.take(6).toList();
    final rest = report.tokens - top.fold<int>(0, (s, m) => s + m.tokens);
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: SizedBox(
        height: 10,
        child: Row(
          children: [
            for (var i = 0; i < top.length; i++)
              if (top[i].tokens > 0)
                Expanded(
                  flex: max(1, top[i].tokens * 1000 ~/ report.tokens),
                  child: Container(
                    margin: const EdgeInsets.only(right: 2),
                    color: modelColor(i),
                  ),
                ),
            if (rest > 0)
              Expanded(
                flex: max(1, rest * 1000 ~/ report.tokens),
                child: Container(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

/// Tokens per model for 7 days, 30 days or everything logged.
class TokenUsageScreen extends StatefulWidget {
  const TokenUsageScreen(this.client, {super.key});

  final TerminalCubit client;

  @override
  State<TokenUsageScreen> createState() => _TokenUsageScreenState();
}

class _TokenUsageScreenState extends State<TokenUsageScreen> {
  int _days = 30;
  late Future<TokenReport> _report = fetchTokens(widget.client, _days);

  void _period(int days) => setState(() {
    _days = days;
    _report = fetchTokens(widget.client, days);
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.uiText('Pemakaian token', 'Token usage')),
      ),
      body: FutureBuilder<TokenReport>(
        future: _report,
        builder: (context, snap) {
          final report = snap.data;
          final daily = report?.daily ?? const <int>[];
          final average = daily.isEmpty
              ? ''
              : _tokenValue(
                  context,
                  daily.fold<int>(0, (sum, day) => sum + day) ~/ daily.length,
                );
          return RefreshIndicator(
            onRefresh: () async {
              _period(_days);
              await _report.catchError((Object _) => TokenReport.fromJson({}));
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Wrap(
                  spacing: 6,
                  children: [
                    for (final (days, label) in [
                      (7, context.uiText('7 hari', '7 days')),
                      (30, context.uiText('30 hari', '30 days')),
                      (0, context.uiText('Semua', 'All time')),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _days == days,
                        onSelected: (_) => _period(days),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (snap.hasError)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('${snap.error}', textAlign: TextAlign.center),
                  )
                else if (report == null ||
                    snap.connectionState != ConnectionState.done)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tokenCount(context, report.tokens),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          [
                            _requestCount(context, report.requests),
                            if (average.isNotEmpty)
                              context.uiText(
                                'rata-rata $average/hari',
                                '$average per day on average',
                              ),
                            if (_days == 0)
                              context.uiText(
                                'grafik 30 hari terakhir',
                                'Chart shows the last 30 days',
                              ),
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 14),
                        DailyBars(report.daily, height: 90),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Model',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              context.uiText('terbanyak dipakai', 'most used'),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (report.models.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              context.uiText(
                                'Belum ada token tercatat.',
                                'No tokens recorded yet.',
                              ),
                            ),
                          ),
                        for (var i = 0; i < report.models.length; i++)
                          _ModelRow(
                            report.models[i],
                            color: modelColor(i),
                            share: report.tokens == 0
                                ? 0
                                : report.models[i].tokens / report.tokens,
                            top: report.models.first.tokens,
                            onTap: () => _showModel(
                              context,
                              report,
                              report.models[i],
                              modelColor(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.uiText(
                      'Dari log CLI di PC (Claude Code, Codex, Pi, OpenCode). '
                          'Token = input + output + cache.',
                      'From CLI logs on the PC (Claude Code, Codex, Pi, OpenCode). '
                          'Token counts include input, output, and cache.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}

class _ModelRow extends StatelessWidget {
  const _ModelRow(
    this.usage, {
    required this.color,
    required this.share,
    required this.top,
    required this.onTap,
  });

  final ModelUsage usage;
  final Color color;
  final double share;
  final int top;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    usage.model,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5),
                  ),
                ),
                const SizedBox(width: 7),
                _Tag(cliName(usage.cli)),
                const Spacer(),
                Text(
                  _tokenValue(context, usage.tokens),
                  style: const TextStyle(fontSize: 13.5),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    '${(share * 100).round()}%',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: top == 0 ? 0 : usage.tokens / top,
                minHeight: 7,
                color: color,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
      ),
    );
  }
}

/// Tokens per day, oldest first; today is the last, lighter bar.
class DailyBars extends StatelessWidget {
  const DailyBars(this.days, {super.key, this.height = 80, this.color});

  final List<int> days;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (days.isEmpty) return SizedBox(height: height);
    final top = max(1, days.reduce(max));
    final today = DateTime.now();
    String label(int i) {
      final back = days.length - 1 - i;
      if (back == 0) return context.uiText('Hari ini', 'Today');
      return '${today.subtract(Duration(days: back)).day}';
    }

    // Seven bars get a label each; a month only every week.
    final every = days.length <= 7 ? 1 : 7;
    return SizedBox(
      height: height + 18,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: Tooltip(
                message: '${label(i)}: ${_tokenValue(context, days[i])}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: max(2, days[i] / top * height),
                      margin: EdgeInsets.symmetric(
                        horizontal: days.length <= 7 ? 4 : 1.2,
                      ),
                      decoration: BoxDecoration(
                        color: i == days.length - 1
                            ? (color ?? scheme.primary)
                            : (color ?? scheme.primary).withValues(alpha: .4),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 18,
                      child: (days.length - 1 - i) % every == 0
                          ? OverflowBox(
                              maxWidth: 60,
                              child: Text(
                                label(i),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: i == days.length - 1
                                      ? scheme.onSurface
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

void _showModel(
  BuildContext context,
  TokenReport report,
  ModelUsage usage,
  Color color,
) {
  final scheme = Theme.of(context).colorScheme;
  final period = switch (report.days) {
    0 => context.uiText('semua waktu', 'all time'),
    final d => context.uiText('$d hari', d == 1 ? '1 day' : '$d days'),
  };
  final share = report.tokens == 0
      ? 0
      : (usage.tokens * 100 / report.tokens).round();
  Widget row(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: scheme.outlineVariant)),
    ),
    child: Row(
      children: [
        Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
        const Spacer(),
        Text(value),
      ],
    ),
  );
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              usage.model,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              '${usage.provider.isEmpty ? '' : '${usage.provider} · '}${cliName(usage.cli)}',
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Text(
              _tokenCount(context, usage.tokens),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            Text(
              '${_requestCount(context, usage.requests)} · '
              '${context.uiText('$share% dari $period', '$share% of $period')}',
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            DailyBars(usage.daily, height: 64, color: color),
            const SizedBox(height: 8),
            row('Input', _tokenValue(context, usage.input)),
            row('Output', _tokenValue(context, usage.output)),
            row(
              context.uiText('Cache dibaca', 'Cache read'),
              _tokenValue(context, usage.cacheRead),
            ),
            row(
              context.uiText('Cache ditulis', 'Cache write'),
              _tokenValue(context, usage.cacheWrite),
            ),
            if (usage.cost > 0)
              row(
                context.uiText('Biaya tercatat CLI', 'Cost from CLI logs'),
                context.uiText(
                  '\$${usage.cost.toStringAsFixed(2).replaceAll('.', ',')}',
                  '\$${usage.cost.toStringAsFixed(2)}',
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
