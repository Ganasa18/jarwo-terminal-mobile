import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/work_log_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_card.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_rows.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_words.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_links.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';

enum _Filter { all, errors, changes }

/// What happens behind the screen, as a terminal: the newest line at the
/// bottom, the agents at work under it. A task's line opens that task alone.
class LogView extends StatefulWidget {
  const LogView(this.scope, {super.key, this.blueprint = ''});
  final WorkScope scope;

  /// Only this blueprint at first; the owner can close the choice.
  final String blueprint;

  @override
  State<LogView> createState() => _LogViewState();
}

class _LogViewState extends State<LogView> {
  final _scroll = ScrollController();
  late String _blueprint = widget.blueprint;
  (String root, String blueprint, String id)? _card;
  var _filter = _Filter.all;

  /// Null while new lines are followed; else what was there when the owner
  /// scrolled up, so nothing moves under their finger.
  (List<LogRow>, List<LiveAgent>)? _held;
  (List<LogRow>, List<LiveAgent>) _shown = (const [], const []);

  /// Words are made once per answer of the PC.
  (Object, Object, List<LogRow>)? _made;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final up = _scroll.offset > 24;
      if (up == (_held != null)) return;
      setState(() => _held = up ? _shown : null);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _follow() {
    setState(() => _held = null);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _pick(VoidCallback change) {
    setState(change);
    _follow();
  }

  List<LogRow> _rows(Object data, Object how, List<LogRow> Function() make) {
    final made = _made;
    if (made != null && identical(made.$1, data) && made.$2 == how) {
      return made.$3;
    }
    final rows = make();
    _made = (data, how, rows);
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final pipeline = widget.scope.pipeline;
    if (!pipeline.can(PipelineCaps.log)) {
      return _terminal(
        const [],
        const [],
        say: pipeline.online
            ? l.text(
                'Perbarui Jarwo Terminal di PC untuk melihat log di sini.',
                'Update Jarwo Terminal on the PC to see the log here.',
              )
            : l.text(
                'Log muncul setelah PC tersambung.',
                'The log appears once your PC is connected.',
              ),
      );
    }
    final card = _card;
    return PopScope(
      canPop: card == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _pick(() => _card = null);
      },
      child: card == null ? _all(l) : _one(l, card),
    );
  }

  Widget _all(InterfaceLanguage l) {
    final state = context.watch<WorkLogCubit>().state;
    final boards = state is Ready<List<BoardLog>>
        ? state.data
        : const <BoardLog>[];
    final picked = [
      for (final b in boards)
        if (_blueprint.isEmpty || b.name == _blueprint) b,
    ];
    final rows = _rows(
      boards,
      (l, _blueprint),
      () => logRows(
        l,
        picked,
        names: picked.length < 2
            ? const {}
            : shortNames(picked.map((b) => (b.root, b.name))),
      ),
    );
    return _terminal(
      switch (_filter) {
        _Filter.all => rows,
        _Filter.errors => [
          for (final r in rows)
            if (r.tone == LogTone.bad) r,
        ],
        _Filter.changes => [
          for (final r in rows)
            if (r.tone == LogTone.warn) r,
        ],
      },
      [
        if (_filter == _Filter.all)
          for (final a in liveAgents(widget.scope))
            if (_blueprint.isEmpty || a.blueprint == _blueprint) a,
      ],
      chips: [
        if (_blueprint.isNotEmpty)
          _chip(
            shortNames([('', _blueprint)]).values.first,
            on: true,
            close: true,
            () => _pick(() => _blueprint = ''),
          ),
        for (final (filter, name) in [
          (_Filter.all, l.text('Semua', 'All')),
          (_Filter.errors, 'Error'),
          (_Filter.changes, l.text('Revisi', 'Changes')),
        ])
          _chip(
            name,
            on: filter == _filter,
            () => _pick(() => _filter = filter),
          ),
      ],
      say: _state(l, state),
    );
  }

  Widget _one(InterfaceLanguage l, (String, String, String) at) {
    final (root, blueprint, id) = at;
    final card = blueprintsOf(widget.scope.pipeline)
        .where((b) => b.$1 == root && b.$2.name == blueprint)
        .expand((b) => b.$2.cards ?? const <WorkCard>[])
        .where((c) => c.id == id)
        .firstOrNull;
    final item = card == null ? null : cardItem(l, root, blueprint, card);
    return BlocProvider(
      key: ValueKey(at),
      create: (context) => CardLogCubit(
        context.read<PipelineCubit>(),
        root: root,
        name: blueprint,
        id: id,
      )..load(),
      child: BlocBuilder<CardLogCubit, LoadState<CardLog>>(
        builder: (context, state) {
          final log = state is Ready<CardLog> ? state.data : null;
          return _terminal(
            log == null
                ? const []
                : _rows(
                    log,
                    (l, id),
                    () => logRows(l, [
                      BoardLog(root, blueprint, log.lines),
                    ], withId: false),
                  ),
            [
              for (final a in liveAgents(widget.scope))
                if (a.root == root &&
                    a.blueprint == blueprint &&
                    a.card.id == id)
                  a,
            ],
            chips: [
              _chip(id, on: true, close: true, () => _pick(() => _card = null)),
            ],
            tools: [
              if (item != null)
                for (final link in [
                  chatLink(context, item),
                  filesLink(context, item, null),
                ])
                  if (link case (final icon, final name, final open))
                    _tool(icon, name, open),
            ],
            head:
                '${log?.title ?? card?.title ?? id}, '
                '${shortNames([(root, blueprint)]).values.first}',
            say: _state(l, state),
          );
        },
      ),
    );
  }

  String? _state<T>(InterfaceLanguage l, LoadState<T> state) => switch (state) {
    Failed<T>(:final error) => uiErrorText(context, error),
    Loading<T>() => l.text('membaca log dari PC…', 'reading the log…'),
    _ => null,
  };

  Widget _terminal(
    List<LogRow> now,
    List<LiveAgent> working, {
    List<Widget> chips = const [],
    List<Widget> tools = const [],
    String? head,
    String? say,
  }) {
    final l = context.interfaceLanguage;
    _shown = (now, working);
    final (rows, live) = _held ?? _shown;
    final lines = <Widget Function()>[
      () => const _Cursor(),
      for (final a in live.reversed)
        () => LiveRow(
          a,
          onTap: _card != null
              ? null
              : () => _pick(() => _card = (a.root, a.blueprint, a.card.id)),
        ),
      if (live.isNotEmpty) () => const SizedBox(height: 10),
      if (rows.isEmpty)
        () => _note(
          say ??
              (_filter == _Filter.all || _card != null
                  ? l.text('Belum ada yang tercatat.', 'Nothing logged yet.')
                  : l.text('Tidak ada.', 'None.')),
        ),
    ];
    return ColoredBox(
      color: LogColors.back,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(spacing: 6, children: chips),
                  ),
                ),
                ...tools,
                _tool(
                  Icons.vertical_align_bottom,
                  l.text('Ikuti baris baru', 'Follow new lines'),
                  _follow,
                  on: _held == null,
                ),
                _tool(
                  Icons.copy,
                  l.text('Salin', 'Copy'),
                  rows.isEmpty ? null : () => unawaited(_copy(rows)),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: LogColors.edge),
          if (head != null) _note(head),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              reverse: true,
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
              itemCount: lines.length + rows.length,
              itemBuilder: (_, i) {
                if (i < lines.length) return lines[i]();
                final at = rows.length - 1 - (i - lines.length);
                final row = rows[at];
                final line = LogRowView(
                  row,
                  onTap: row.id.isEmpty
                      ? null
                      : () => _pick(
                          () => _card = (row.root, row.blueprint, row.id),
                        ),
                );
                if (!startsDay(at == 0 ? null : rows[at - 1], row)) return line;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [_note(logDay(l, row)), line],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copy(List<LogRow> rows) async {
    final messenger = ScaffoldMessenger.of(context);
    final done = context.uiText('Log disalin.', 'Log copied.');
    await Clipboard.setData(
      ClipboardData(text: rows.map((r) => r.plain).join('\n')),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
    child: Text(text, style: logStyle(LogColors.dim)),
  );

  Widget _chip(
    String name,
    VoidCallback onTap, {
    required bool on,
    bool close = false,
  }) => Semantics(
    button: true,
    selected: on,
    child: Material(
      color: on ? LogColors.chip : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(color: on ? Colors.transparent : LogColors.chipEdge),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name, style: logStyle(on ? LogColors.text : LogColors.dim)),
              if (close)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(Icons.close, size: 14, color: LogColors.text),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _tool(
    IconData icon,
    String name,
    VoidCallback? onTap, {
    bool on = false,
  }) => IconButton(
    tooltip: name,
    visualDensity: VisualDensity.compact,
    onPressed: onTap,
    icon: Icon(icon, size: 19, color: on ? LogColors.good : LogColors.dim),
  );
}

class _Cursor extends StatelessWidget {
  const _Cursor();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      width: 8,
      height: 15,
      margin: const EdgeInsets.fromLTRB(12, 4, 0, 0),
      color: LogColors.dim,
    ),
  );
}
