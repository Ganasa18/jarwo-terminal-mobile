import 'dart:async';
import 'dart:ui' as ui;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_words.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';
import 'package:jarwo_terminal_mobile/theme/app_text.dart';

/// An item between its row ([page] 0) and the top of its page ([page] 1): the
/// same title and state grow, so the row turns into the page.
class WorkHead extends StatelessWidget {
  const WorkHead(this.item, {super.key, this.page = 0});
  final WorkItem item;
  final double page;

  @override
  Widget build(BuildContext context) {
    double mix(double row, double full) => ui.lerpDouble(row, full, page)!;
    final small = rowDetail(context).copyWith(fontSize: 14);
    final what = switch (item.road) {
      null => '',
      final r when r.merged => mergedText(
        context.interfaceLanguage,
        r.cards.length,
      ),
      final r => r.lead,
    };
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: mix(16, 20), vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: mix(6, 10)),
            child: Dot(item.needsYou ? AppColors.ask : Colors.transparent),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  item.title,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: mix(15.5, AppText.title.fontSize!),
                    height: 1.3,
                    // A title on its page, like mail in the list.
                    fontWeight: FontWeight.lerp(
                      item.needsYou ? FontWeight.w700 : FontWeight.w400,
                      FontWeight.w700,
                      page,
                    ),
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Stack(
                  children: [
                    // On the page the road says how it stands.
                    Opacity(
                      opacity: what.isEmpty ? 1 : 1 - page,
                      child: Text(
                        item.state,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: small.copyWith(
                          fontSize: mix(14, 13),
                          color: item.needsYou
                              ? AppColors.ink(context, AppColors.ask)
                              : null,
                        ),
                      ),
                    ),
                    if (what.isNotEmpty && page > 0)
                      Opacity(
                        opacity: page,
                        child: Text(
                          what,
                          maxLines: 2,
                          style: small.copyWith(fontSize: mix(14, 13)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(whenText(context, item.at), style: small),
        ],
      ),
    );
  }
}

class Dot extends StatelessWidget {
  const Dot(this.color, {super.key});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 9,
    height: 9,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A row that turns into the page of its [item]. [child] is what it shows in
/// this list.
class WorkRow extends StatelessWidget {
  const WorkRow(this.item, {super.key, required this.child});
  final WorkItem item;
  final Widget child;

  @override
  Widget build(BuildContext context) => Hero(
    tag: item.key,
    child: Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: InkWell(
        onTap: item.hasPage
            ? () => unawaited(
                context.router.push<void>(WorkItemRoute(item: item)),
              )
            : item.open == null
            ? null
            : () => item.open!(context),
        child: child,
      ),
    ),
  );
}
