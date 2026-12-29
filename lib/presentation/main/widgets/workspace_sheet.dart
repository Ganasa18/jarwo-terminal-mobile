import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';

/// The workspaces of the PC. The picked one is what Tasks, QA and the
/// blueprints are about from then on. False when none was picked.
Future<bool> pickWorkspace(BuildContext context) async {
  final pipeline = context.read<PipelineCubit>();
  final picked = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: workspaceRows(context, (path) {
          Navigator.of(sheet).pop(path);
        }),
      ),
    ),
  );
  if (picked != null) pipeline.selectRoot(picked);
  return picked != null;
}

List<Widget> workspaceRows(BuildContext context, ValueChanged<String> onPick) {
  final root = context.read<PipelineCubit>().state.root;
  return [
    for (final w in context.read<TerminalCubit>().state.workspaces)
      ListTile(
        leading: const Icon(Icons.folder_outlined),
        title: Text(w.name.isEmpty ? w.path : w.name),
        subtitle: Text(w.path, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: w.path == root ? const Icon(Icons.check) : null,
        onTap: () => onPick(w.path),
      ),
  ];
}
