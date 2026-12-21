import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../controllers/terminal_cubit.dart';
import '../../../../domain/chat.dart';
import '../../../../domain/design.dart';
import 'chat_view.dart';
import 'design_card.dart';

/// The designs one session showed: Buddy's list when the page opens, then
/// each new one as its `design` event arrives.
class DesignFeed {
  DesignFeed(this._client, this._session, this._changed) {
    _live = _client.designs.where((d) => d.session == _session).listen(_add);
    unawaited(_fetch());
  }

  final TerminalCubit _client;
  final String _session;
  final VoidCallback _changed;
  final _sets = <String, DesignSet>{};
  late final StreamSubscription<DesignSet> _live;
  DateTime _fetched = DateTime(0);
  bool _loaded = false;

  void dispose() => unawaited(_live.cancel());

  void _add(DesignSet set) {
    _sets[set.id] = set;
    _changed();
  }

  Future<void> _fetch() async {
    final state = _client.state;
    if (!state.connected || !state.capabilities.contains('designs')) return;
    _fetched = DateTime.now();
    try {
      final frame = await _client.request('designs', {'id': _session});
      for (final item in frame['items'] as List? ?? const []) {
        if (item is Json) _sets[text(item, 'id')] = DesignSet.fromJson(item);
      }
      _loaded = true;
      _changed();
    } on Object {
      // Shown as loading; a later build asks again.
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
