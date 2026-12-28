import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_parts.dart';

/// The designs one session showed: Buddy's list when the page opens, then
/// each new one as its `design` event arrives.
class DesignFeed {
  DesignFeed(this._client, this._session, this._changed) {
    _live = _client.designs.where((d) => d.session == _session).listen(_add);
    _connection = _client.stream
        .map(
          (state) => state.connected && state.capabilities.contains('designs'),
        )
        .distinct()
        .listen((ready) {
          if (ready) refresh();
        });
    unawaited(_fetch());
  }

  final TerminalCubit _client;
  final String _session;
  final VoidCallback _changed;
  final _sets = <String, DesignSet>{};

  /// When a set came in while the page was open.
  final _arrived = <String, DateTime>{};
  late final StreamSubscription<DesignSet> _live;
  late final StreamSubscription<bool> _connection;
  Timer? _retry;
  bool _closed = false, _fetching = false, _again = false;
  DateTime _fetched = DateTime(0);
  bool _loaded = false;

  void dispose() {
    _closed = true;
    _retry?.cancel();
    unawaited(_connection.cancel());
    unawaited(_live.cancel());
  }

  /// How long a set that just arrived may stand in for its transcript row.
  static const _ahead = Duration(minutes: 1);

  /// Terminal text has no tool results: the newest set stays at its end. In a
  /// [transcript] a set has its own row, which may be further back than what
  /// was loaded: only one that just arrived is shown ahead of it.
  List<ChatItem> items(List<ChatItem> rows, {required bool transcript}) {
    if (_sets.isEmpty) return rows;
    final latest = _sets.values.reduce((a, b) => a.at > b.at ? a : b);
    final arrived = _arrived[latest.id];
    if (transcript &&
        (arrived == null || DateTime.now().difference(arrived) > _ahead)) {
      return rows;
    }
    if (rows.any((row) => isDesignTool(row) && designIdOf(row) == latest.id)) {
      return rows;
    }
    return [
      ...rows,
      ChatItem(
        ChatKind.tool,
        '',
        name: 'tampilkan_desain',
        result: '[design:${latest.id}]',
      ),
    ];
  }

  bool _merge(DesignSet set) {
    if (set.id.isEmpty ||
        set.screens.isEmpty ||
        set.session.isNotEmpty && set.session != _session ||
        _sets.containsKey(set.id)) {
      return false;
    }
    _sets[set.id] = set;
    return true;
  }

  void _add(DesignSet set) {
    if (_closed || !_merge(set)) return;
    _arrived[set.id] = DateTime.now();
    _changed();
  }

  void refresh() => unawaited(_fetch());

  Future<void> _fetch() async {
    final state = _client.state;
    if (_closed ||
        !state.connected ||
        !state.capabilities.contains('designs')) {
      return;
    }
    if (_fetching) {
      _again = true;
      return;
    }
    _retry?.cancel();
    _fetching = true;
    _fetched = DateTime.now();
    try {
      final frame = await _client.request('designs', {'id': _session});
      if (_closed) return;
      var changed = !_loaded;
      for (final item in frame['items'] as List? ?? const []) {
        if (item is Json && _merge(DesignSet.fromJson(item))) changed = true;
      }
      _loaded = true;
      if (changed) _changed();
    } on Object {
      if (!_closed) _retry = Timer(const Duration(seconds: 10), refresh);
    } finally {
      _fetching = false;
      if (_again && !_closed) {
        _again = false;
        refresh();
      }
    }
  }

  /// The card for a design tool call in [items], or null for any other item.
  Widget? card(
    ChatItem item,
    List<ChatItem> items,
    ChatImages images,
    DesignActions actions,
  ) {
    if (!isDesignTool(item)) return null;
    final id = designIdOf(item);
    // Still running, or refused: the tool step shows what happened.
    if (id.isEmpty) return null;
    final set = _sets[id];
    if (set == null &&
        DateTime.now().difference(_fetched) > const Duration(seconds: 10)) {
      unawaited(_fetch());
    }
    // A script that only mentions the tool (grep, sed on its source) is a
    // design call only if Buddy knows the set; otherwise keep the tool step.
    if (set == null && _loaded && !item.name.contains('tampilkan_desain')) {
      return null;
    }
    return DesignCard(
      key: ValueKey(id),
      set: set,
      history: _sets.values,
      answered: answeredDesigns(items).contains(id),
      images: images,
      actions: actions,
    );
  }
}
