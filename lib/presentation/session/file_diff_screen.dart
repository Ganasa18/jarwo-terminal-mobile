import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

class FileDiffScreen extends StatefulWidget {
  const FileDiffScreen({
    required this.sessionId,
    required this.path,
    required this.onDraft,
  });
  final String sessionId, path;
  final void Function(String? path, bool proceed) onDraft;
  @override
  State<FileDiffScreen> createState() => _FileDiffScreenState();
}

class _FileDiffScreenState extends State<FileDiffScreen> {
  Json? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<TerminalCubit>().request('file_diff', {
        'id': widget.sessionId,
        'path': widget.path,
      });
      if (mounted) setState(() => _data = data);
    } on Object catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _draft(bool proceed) {
    Navigator.of(context).pop();
    widget.onDraft(widget.path, proceed);
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final lines = diffLines(data == null ? '' : text(data, 'patch'));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.path, style: const TextStyle(fontSize: 14)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(_error!),
                          ),
                          TextButton(
                            onPressed: () => unawaited(_load()),
                            child: Text(
                              context.uiText('Coba lagi', 'Try again'),
                            ),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (data?['binary'] == true)
                            Text(
                              context.uiText(
                                'File biner. Diff teks tidak tersedia.',
                                'This is a binary file. A text diff is unavailable.',
                              ),
                            )
                          else if (lines.isEmpty)
                            Text(
                              context.uiText(
                                'Tidak ada diff teks yang bisa ditampilkan.',
                                'No text diff to display.',
                              ),
                            )
                          else
                            SelectionArea(
                              child: CodeBlock(
                                lines.map((l) => l.text).join('\n'),
                                marks: lines.map((l) => l.mark).toList(),
                                language: languageOf(widget.path),
                                numbers: false,
                              ),
                            ),
                          if (data?['truncated'] == true)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                context.uiText(
                                  'Diff terlalu besar; hanya sebagian ditampilkan. Tinjau lengkap di PC.',
                                  'Showing part of the diff. Review the full diff on the PC.',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            if (!_loading && _error == null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _draft(false),
                        child: Text(
                          context.uiText('Minta ubah…', 'Request changes…'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _draft(true),
                        child: Text(
                          context.uiText('Oke, lanjut', 'Looks good, continue'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
