import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/presentation/session/qa_detail_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_card.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';

class QaFeed extends ChangeNotifier {
  QaFeed(this.client, this.parent, VoidCallback changed) {
    addListener(changed);
    updates = client.qaUpdates.listen((r) {
      if (r.isEmpty) {
        refresh();
      } else if (merge(r)) {
        notifyListeners();
      }
    });
    connection = client.stream
        .map((s) => s.connected && s.capabilities.contains('qa_chat_v1'))
        .distinct()
        .listen((ready) {
          if (ready) refresh();
        });
    refresh();
  }
  final TerminalCubit client;
  final String parent;
  late final StreamSubscription<Json> updates;
  late final StreamSubscription<bool> connection;
  final runs = <String, Json>{};
  bool closed = false;
  Timer? retry;
  bool merge(Json r) {
    final id = text(r, 'id');
    if (id.isEmpty ||
        r['parent'] != parent ||
        number(r, 'version') <= number(runs[id] ?? {}, 'version')) {
      return false;
    }
    runs[id] = r;
    return true;
  }

  Future<void> refresh() async {
    retry?.cancel();
    if (!client.state.connected ||
        !client.state.capabilities.contains('qa_chat_v1')) {
      return;
    }
    try {
      final response = await client.request('qa_runs', {'id': parent});
      if (closed) return;
      var changed = false;
      for (final r in objects(response['items'])) {
        if (merge(r)) changed = true;
      }
      if (changed) notifyListeners();
    } catch (_) {
      if (!closed) retry = Timer(const Duration(seconds: 5), refresh);
    }
  }

  @override
  void dispose() {
    closed = true;
    retry?.cancel();
    connection.cancel();
    updates.cancel();
    super.dispose();
  }

  List<ChatItem> items(List<ChatItem> rows) => qaItems(rows, runs);
  Widget? card(ChatItem item, String cwd, ValueChanged<String> draft) {
    if (item is! _QaItem) return null;
    final id = item.id;
    return QaCard(
      run: runs[id]!,
      open: (context) async {
        final tester = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => QaDetailScreen(feed: this, id: id, cwd: cwd, draft: draft),
          ),
        );
        if (tester == true && context.mounted && !closed) {
          await Navigator.of(context).push(AppRoutes.session(id));
          if (!closed) client.attach(parent);
        }
      },
    );
  }
}

class _QaItem extends ChatItem {
  _QaItem(this.id)
    : super(ChatKind.tool, '', name: 'qa_uji', result: '[qa:$id]');
  final String id;
}

List<ChatItem> qaItems(List<ChatItem> rows, Map<String, Json> runs) {
  if (runs.isEmpty) return rows;
  final remaining = runs.keys.toSet();
  final out = <ChatItem>[];
  for (final row in rows) {
    if (row.kind != ChatKind.tool || !row.result.contains('[qa:')) {
      out.add(row);
      continue;
    }
    var matched = false;
    for (final m in RegExp(r'\[qa:([^\]]+)\]').allMatches(row.result)) {
      final id = m[1]!;
      if (!runs.containsKey(id)) continue;
      matched = true;
      if (remaining.remove(id)) out.add(_QaItem(id));
    }
    if (!matched) out.add(row);
  }
  // A run whose row is not among [rows] goes last while it is news. Later its
  // row is only further back than what was loaded.
  final since = DateTime.now().millisecondsSinceEpoch - 10 * 60 * 1000;
  bool news(String id) {
    final ended = number(runs[id]!, 'ended');
    return ended == 0 || ended > since;
  }

  return out..addAll(remaining.where(news).map(_QaItem.new));
}
