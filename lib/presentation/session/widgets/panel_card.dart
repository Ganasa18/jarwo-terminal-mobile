import 'package:flutter/material.dart';

import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/cli_panel.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/ask_card.dart';

/// What the CLI's own command shows (`/usage`): limits as bars, the rest
/// under them. What the CLI wrote is never translated.
class PanelCard extends StatelessWidget {
  const PanelCard({
    super.key,
    required this.panel,
    required this.onClose,
    required this.onKey,
    required this.onTerminal,
    this.maxHeight,
  });

  final CliPanel panel;
  final VoidCallback onClose, onTerminal;
  final void Function(String data) onKey;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final quiet = Theme.of(context).colorScheme.onSurfaceVariant;
    final (blocks, more) = cliBlocks(panel.text);
    final parts = [for (final block in blocks) _block(context, block)];
    if (more) {
      parts.add(
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: quiet),
              onPressed: onTerminal,
              child: Text(
                context.uiText('Lihat di Terminal', 'View in Terminal'),
              ),
            ),
          ),
        ),
      );
    }
    // The limits are what `/usage` is asked for; the rest is a tap away.
    final limits = panel.name == 'usage'
        ? blocks.lastIndexWhere((b) => b is CliMeter) + 1
        : 0;
    return AskCard(
      title: switch (panel.name) {
        'usage' => context.uiText('Pemakaian', 'Usage'),
        'status' => context.uiText('Status sesi', 'Session status'),
        'context' => context.uiText('Isi konteks', 'Context contents'),
        'help' => context.uiText('Bantuan', 'Help'),
        'session' => context.uiText('Info sesi', 'Session info'),
        'hotkeys' => context.uiText('Pintasan keyboard', 'Keyboard shortcuts'),
        'changelog' => context.uiText('Catatan versi', 'Release notes'),
        final name => '/$name',
      },
      onClose: onClose,
      maxHeight: maxHeight,
      children: [
        if (panel.text.isEmpty)
          AskText(
            panel.settled
                ? context.uiText(
                    'Perintah ini tidak menampilkan apa pun.',
                    'This command showed nothing.',
                  )
                : context.uiText(
                    'Menunggu terminal…',
                    'Waiting for the terminal…',
                  ),
          )
        else if (limits == 0 || limits == parts.length)
          ...parts
        else ...[
          ...parts.take(limits),
          Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              key: const ValueKey('details'),
              shape: const Border(),
              collapsedShape: const Border(),
              tilePadding: const EdgeInsets.symmetric(horizontal: 20),
              title: Text(
                context.uiText('Rincian', 'Details'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: quiet,
                ),
              ),
              children: parts.skip(limits).toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _block(BuildContext context, CliBlock block) => switch (block) {
    CliMeter() => _Meter(block),
    CliRows(:final rows) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (name, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: name.endsWith('%') ? 1 : 2,
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: name.endsWith('%') ? 6 : 3,
                    child: Text(value, style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
    CliChoices(:final choices) => Column(
      children: [
        for (final (i, choice) in choices.indexed)
          AskRow(
            name: choice.name,
            about: choice.about,
            number: i + 1,
            on: choice.on,
            onTap: () {
              final steps = i - choices.indexWhere((c) => c.on);
              onKey('${(steps > 0 ? '\x1b[B' : '\x1b[A') * steps.abs()}\r');
            },
          ),
      ],
    ),
    CliText(kind: CliTextKind.head, :final text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    CliText(kind: CliTextKind.columns, :final text) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Text(
        text,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
      ),
    ),
    CliText(:final text) => AskText(text),
  };
}

class _Meter extends StatelessWidget {
  const _Meter(this.meter);

  final CliMeter meter;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final CliMeter(:label, :percent, :left, :note) = meter;
    // Used up this far, a limit takes the warning colour.
    final nearly = (left ? 100 - percent : percent) >= 80;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  switch (label) {
                    'Current session' => context.uiText('Sesi saat ini', label),
                    'Current week (all models)' => context.uiText(
                      'Minggu ini, semua model',
                      'This week, all models',
                    ),
                    '5h limit' => context.uiText('Limit 5 jam', '5-hour limit'),
                    'Weekly limit' => context.uiText('Limit mingguan', label),
                    _ => label,
                  },
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                left
                    ? context.uiText('$percent% tersisa', '$percent% left')
                    : context.uiText('$percent% terpakai', '$percent% used'),
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Container(
              height: 5,
              color: scheme.onSurface.withValues(alpha: .14),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: percent.clamp(0, 100) / 100,
                heightFactor: 1,
                child: ColoredBox(
                  color: nearly ? JarwoColors.ask : scheme.onSurface,
                ),
              ),
            ),
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              context.uiText('Direset $note', 'Resets $note'),
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}
