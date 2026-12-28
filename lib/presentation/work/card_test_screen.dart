import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_sheets.dart';

/// The QA of one task: the VM's screen while it is tested, then what was
/// recorded.
@RoutePage()
class CardTestScreen extends StatefulWidget {
  const CardTestScreen({super.key, required this.name, required this.id});
  final String name, id;

  @override
  State<CardTestScreen> createState() => _CardTestScreenState();
}

class _CardTestScreenState extends State<CardTestScreen> {
  late final PipelineCubit _pipeline = context.read<PipelineCubit>();

  /// The blueprint was opened for this page alone.
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    if (_pipeline.state.openName == widget.name) return;
    _opened = true;
    // Opening emits a new state: never during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_pipeline.open(widget.name));
    });
  }

  @override
  void dispose() {
    if (_opened) _pipeline.leave(widget.name);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final p = state.openName == widget.name ? state.snapshot : null;
    final c = p?.card(widget.id);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TwoLineTitle(
          c?.title ?? widget.id,
          '${widget.id} · ${widget.name}',
        ),
      ),
      body: c != null
          ? ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                QaMonitor(
                  card: c,
                  root: state.root,
                  name: widget.name,
                  online: state.online,
                  client: state.can('pipeline_qa_media_v1')
                      ? context.read<TerminalCubit>()
                      : null,
                ),
              ],
            )
          : Center(
              child: p == null
                  ? const CircularProgressIndicator()
                  : Text(
                      context.uiText(
                        'Tugas ini sudah tidak ada.',
                        'This task is gone.',
                      ),
                    ),
            ),
    );
  }
}
