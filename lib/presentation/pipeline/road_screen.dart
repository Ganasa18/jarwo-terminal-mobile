import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/road.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_view.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_words.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

const roadTitle = TextStyle(
  fontSize: 25,
  height: 1.2,
  fontWeight: FontWeight.w700,
  letterSpacing: -.3,
);

/// The road that issue [id] is on, as the PC listed it last.
Road? roadOf(BuildContext context, String root, String name, String id) {
  for (final (r, b) in blueprintsOf(context.watch<PipelineCubit>().state)) {
    if (r == root && b.name == name) return b.roadOf(id);
  }
  return null;
}

/// How far one task is: its stations. The steps inside show once one is
/// entered.
@RoutePage()
class RoadScreen extends StatelessWidget {
  const RoadScreen({
    super.key,
    required this.root,
    required this.name,
    required this.id,
  });
  final String root, name, id;

  /// It fades in over the page it came from, while its line is drawn.
  static Widget transition(
    BuildContext context,
    Animation<double> a,
    Animation<double> b,
    Widget child,
  ) {
    final eased = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: const Interval(0, .55)),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .03),
          end: Offset.zero,
        ).animate(eased),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final road = roadOf(context, root, name, id);
    final left = road == null ? '' : leftText(l, road);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          'Pipeline',
          style: rowDetail(context).copyWith(fontSize: 15),
        ),
      ),
      body: road == null || road.stops.isEmpty
          ? RoadGone(name: name)
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(road.name, style: roadTitle),
                      const SizedBox(height: 4),
                      Text(
                        left.isEmpty ? roadText(l, road) : left,
                        style: rowDetail(context).copyWith(fontSize: 14.5),
                      ),
                    ],
                  ),
                ),
                RoadView(reach: road.at, [
                  for (final stop in road.stops)
                    RoadSign(
                      stopLook(l, stop.key).$1,
                      stopLook(l, stop.key).$2,
                      stopText(l, road, stop),
                      stop.state,
                      onTap: stop.steps.isEmpty
                          ? null
                          : () => unawaited(
                              context.router.push<void>(
                                StageRoute(
                                  root: root,
                                  name: name,
                                  id: id,
                                  stop: stop.key,
                                ),
                              ),
                            ),
                    ),
                ]),
              ],
            ),
    );
  }
}

class RoadGone extends StatelessWidget {
  const RoadGone({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        context.uiText(
          'Tugas ini sudah tidak ada di $name.',
          'This task is no longer in $name.',
        ),
        textAlign: TextAlign.center,
        style: rowDetail(context).copyWith(fontSize: 14.5),
      ),
    ),
  );
}
