import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/label/section_label.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';

Future<void> showHandoff(BuildContext context, TerminalSession source) async {
  final client = context.read<TerminalCubit>();
  if (!client.state.capabilities.contains('handoff')) {
    showFailure(
      context,
      context.uiText(
        'Pindah agen memerlukan pembaruan Remote HP di Buddy.',
        'Switching agents requires an update to Remote HP in Buddy.',
      ),
    );
    return;
  }
  final id = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _HandoffSheet(source: source),
  );
  if (id != null && context.mounted) {
    context.openSession(id);
  }
}

class _HandoffSheet extends StatefulWidget {
  const _HandoffSheet({required this.source});
  final TerminalSession source;
  @override
  State<_HandoffSheet> createState() => _HandoffSheetState();
}

class _HandoffSheetState extends State<_HandoffSheet> {
  final _markdown = TextEditingController();
  final _choice = <String, dynamic>{
    'summary': true,
    'turns': true,
    'files': true,
    'todo': true,
    'transcript': true,
  };
  String? _target, _base;
  Object? _error;
  String _sourceAction = 'keep';
  int _transcriptBytes = 0;
  bool _busy = false;
  @override
  void dispose() {
    _markdown.dispose();
    super.dispose();
  }

  Future<void> _preview() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await context.read<TerminalCubit>().request(
        'handoff_preview',
        {'id': widget.source.id, 'choice': _choice},
      );
      if (mounted) {
        setState(() {
          _base = text(result, 'base');
          _markdown.text = text(result, 'markdown');
          _transcriptBytes = number(result, 'transcript_bytes');
        });
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await context
          .read<TerminalCubit>()
          .request('handoff_start', {
            'id': widget.source.id,
            'target': _target,
            'markdown': _markdown.text,
            'choice': _choice,
            'base': _base,
            'source_action': _sourceAction,
          });
      if (mounted) {
        Navigator.pop(context, text(result['session'] as Json, 'id'));
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TerminalCubit>().state;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.uiText(
                'Lanjutkan di agen lain',
                'Continue with another agent',
              ),
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              context.uiText(
                'Dari ${widget.source.agent} · ${widget.source.turns} giliran',
                'From ${widget.source.agent} · ${widget.source.turns} ${widget.source.turns == 1 ? 'turn' : 'turns'}',
              ),
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _target,
                      decoration: InputDecoration(
                        labelText: context.uiText(
                          'Agen & runtime tujuan',
                          'Target agent and runtime',
                        ),
                      ),
                      items: [
                        for (final a in state.agents.where(
                          (a) => a.id != widget.source.agent,
                        ))
                          DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              '${a.name} · ${a.runtime}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _target = value),
                    ),
                    SectionLabel(
                      context.uiText('YANG DIBAWA', 'INCLUDE IN HANDOFF'),
                    ),
                    Card(
                      child: Column(
                        children: [
                          for (final (key, label) in [
                            (
                              'summary',
                              context.uiText(
                                'Ringkasan tujuan & keputusan',
                                'Goals and decisions',
                              ),
                            ),
                            (
                              'turns',
                              context.uiText(
                                'Giliran terakhir',
                                'Recent turns',
                              ),
                            ),
                            (
                              'files',
                              context.uiText(
                                'File disentuh + diff',
                                'Changed files and diffs',
                              ),
                            ),
                            (
                              'todo',
                              context.uiText('TODO terbuka', 'Open tasks'),
                            ),
                            (
                              'transcript',
                              context.uiText(
                                'Transkrip lengkap',
                                'Full transcript',
                              ),
                            ),
                          ])
                            CheckboxListTile(
                              value: _choice[key] == true,
                              dense: true,
                              title: Text(
                                label,
                                style: const TextStyle(fontSize: 13),
                              ),
                              onChanged: _busy
                                  ? null
                                  : (value) => setState(() {
                                      _choice[key] = value ?? false;
                                      _base = null;
                                    }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _sourceAction,
                      decoration: InputDecoration(
                        labelText: context.uiText(
                          'Sesi asal',
                          'Original session',
                        ),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'keep',
                          child: Text(
                            context.uiText('Biarkan jalan', 'Keep running'),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'close',
                          child: Text(
                            context.uiText(
                              'Hentikan setelah pindah',
                              'Stop after handoff',
                            ),
                          ),
                        ),
                      ],
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _sourceAction = v!),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _busy || !state.connected ? null : _preview,
                      child: Text(
                        context.uiText(
                          'Muat ringkasan untuk ditinjau',
                          'Load summary for review',
                        ),
                      ),
                    ),
                    if (_base != null) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _markdown,
                        minLines: 6,
                        maxLines: 12,
                        enabled: !_busy,
                        decoration: InputDecoration(
                          labelText: context.uiText(
                            'Lihat & edit ringkasan',
                            'View and edit summary',
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.uiText(
                          'Transkrip: $_transcriptBytes byte',
                          'Transcript: $_transcriptBytes ${_transcriptBytes == 1 ? 'byte' : 'bytes'}',
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(uiErrorText(context, _error!)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed:
                  !_busy && state.connected && _target != null && _base != null
                  ? _start
                  : null,
              child: Text(
                _busy
                    ? context.uiText('Memproses…', 'Processing…')
                    : context.uiText(
                        'Mulai di agen tujuan',
                        'Start with target agent',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
