import 'dart:async';

import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';

/// A log that is read again each time the PC says something changed, and
/// when the connection is back. What is shown stays until then.
abstract class _LiveLogCubit<T> extends LoadCubit<T> {
  _LiveLogCubit(this.pipeline) {
    _online = pipeline.state.online;
    _events = pipeline.api.events.listen((event) {
      final root = text(event, 'root');
      if (!concerns(root, text(event, 'name'))) return;
      _soon?.cancel();
      _soon = Timer(const Duration(milliseconds: 400), refresh);
    });
    _state = pipeline.stream.listen((state) {
      final back = state.online && !_online;
      _online = state.online;
      if (back) again();
    });
  }

  final PipelineCubit pipeline;
  late final StreamSubscription<Json> _events;
  late final StreamSubscription<PipelineState> _state;
  late bool _online;
  Timer? _soon;

  bool concerns(String root, String name);

  bool get supported => pipeline.state.can(PipelineCaps.log);

  void refresh() {
    if (!isClosed && _online && supported) unawaited(load(quiet: true));
  }

  /// Everything, also what no event named: after the connection was gone.
  void again() => refresh();

  @override
  Future<void> close() async {
    _soon?.cancel();
    await _events.cancel();
    await _state.cancel();
    return super.close();
  }
}

/// What happened in every blueprint of the chosen workspaces.
class WorkLogCubit extends _LiveLogCubit<List<BoardLog>> {
  WorkLogCubit(super.pipeline);

  Set<String> _roots = const {};
  final _known = <String, List<BoardLog>>{};
  final _old = <String>{};

  /// The workspaces to show; asks for the ones not read yet.
  void watch(Set<String> roots) {
    if (roots.length == _roots.length && roots.containsAll(_roots)) return;
    _roots = roots;
    refresh();
  }

  @override
  bool concerns(String root, String name) {
    if (root.isEmpty) {
      _old.addAll(_known.keys);
      return true;
    }
    _old.add(root);
    return _roots.contains(root);
  }

  @override
  Future<List<BoardLog>> fetch() async {
    final roots = _roots;
    for (final root in roots) {
      if (_known.containsKey(root) && !_old.contains(root)) continue;
      _old.remove(root);
      try {
        _known[root] = await pipeline.api.logs(root);
      } on Object {
        _old.add(root);
        // One workspace that does not answer hides nothing of the others.
        if (roots.length == 1) rethrow;
      }
    }
    return [for (final root in roots) ...?_known[root]];
  }

  @override
  void again() {
    _old.addAll(_known.keys);
    super.again();
  }
}

/// One task with what its agents ran; while they work it is read again every
/// few seconds, for a command is no event.
class CardLogCubit extends _LiveLogCubit<CardLog> {
  CardLogCubit(
    super.pipeline, {
    required this.root,
    required this.name,
    required this.id,
  }) {
    _again = Timer.periodic(const Duration(seconds: 8), (_) => refresh());
  }

  final String root, name, id;
  late final Timer _again;

  @override
  bool concerns(String root, String name) =>
      (root.isEmpty || root == this.root) &&
      (name.isEmpty || name == this.name);

  @override
  Future<CardLog> fetch() => pipeline.api.cardLog(root, name, id);

  @override
  Future<void> close() {
    _again.cancel();
    return super.close();
  }
}
