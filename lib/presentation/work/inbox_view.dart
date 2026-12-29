import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_row.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// Like mail: what needs the owner is bold and first, then the latest news of
/// every task.
class InboxView extends StatelessWidget {
  const InboxView(this.items, {super.key});
  final List<WorkItem> items;

  @override
  Widget build(BuildContext context) => ListView.builder(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.only(bottom: 24),
    itemCount: items.isEmpty ? 2 : items.length + 1,
    itemBuilder: (context, i) {
      if (i == 0) return const PipelineNotices();
      if (items.isEmpty) return const _Calm();
      final item = items[i - 1];
      return Column(
        key: ValueKey(item.key),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WorkRow(item, child: WorkHead(item)),
          const Divider(height: 1),
        ],
      );
    },
  );
}

class _Calm extends StatelessWidget {
  const _Calm();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 52, 24, 40),
    child: Column(
      children: [
        Icon(
          Icons.check_circle_outline,
          size: 44,
          color: AppColors.ink(context, AppColors.done),
        ),
        const SizedBox(height: 14),
        Text(
          context.uiText(
            'Tidak ada yang menunggu kamu',
            'Nothing is waiting for you',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          context.uiText(
            'HP berbunyi kalau ada yang perlu kamu jawab.',
            'Your phone rings when something needs an answer.',
          ),
          textAlign: TextAlign.center,
          style: rowDetail(context).copyWith(fontSize: 14.5, height: 1.45),
        ),
      ],
    ),
  );
}
