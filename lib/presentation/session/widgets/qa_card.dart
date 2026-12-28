import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

String qaStatus(BuildContext c, Json r) => switch (r['status']) {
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

bool qaActive(Json r) =>
    number(r, 'ended') == 0 &&
    const {'starting', 'running', 'saving', 'cancelling'}.contains(r['status']);

class QaCard extends StatelessWidget {
  const QaCard({super.key, required this.run, required this.open});
  final Json run;
  final ValueChanged<BuildContext> open;
  @override
  Widget build(BuildContext context) {
    final live = qaActive(run);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.science_outlined, color: AppColors.qa),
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
                    qaStatus(context, run),
                    style: TextStyle(
                      color: live
                          ? AppColors.busy
                          : run['status'] == 'passed'
                          ? AppColors.done
                          : AppColors.qa,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            QaSummary(run),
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

class QaSummary extends StatelessWidget {
  const QaSummary(this.run, {super.key});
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
            if (!qaActive(run))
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
                    color: AppColors.done,
                  ),
                  'failed' => const Icon(
                    Icons.highlight_off,
                    color: AppColors.qa,
                  ),
                  _ when i == current && run['status'] == 'running' =>
                    const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  _ => const Icon(
                    Icons.radio_button_unchecked,
                    color: AppColors.accent,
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
