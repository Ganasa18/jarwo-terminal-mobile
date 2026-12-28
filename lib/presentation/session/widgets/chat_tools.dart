import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';

IconData _toolIcon(String kind) => switch (kind) {
  'read' => Icons.description_outlined,
  'edit' => Icons.edit_outlined,
  'search' => Icons.search,
  'web' => Icons.public,
  'plan' => Icons.checklist,
  'wait' => Icons.hourglass_empty,
  _ => Icons.terminal_rounded,
};

/// Lines added and removed by edit steps, for the green/red badge.
(int, int) _diffStat(List<ChatItem> tools) {
  var added = 0, removed = 0;
  for (final tool in tools) {
    if (tool.name == 'file_change') {
      try {
        final data = jsonDecode(tool.text);
        if (data is Json) {
          if (data['add'] case final int n) added += n;
          if (data['del'] case final int n) removed += n;
        }
      } on FormatException {
        // A truncated tool input has no reliable counts.
      }
      continue;
    }
    if (summarizeTool(tool.name, tool.text).kind != 'edit') continue;
    for (final (mark, _) in _detail(tool)) {
      if (mark == '+') added++;
      if (mark == '-') removed++;
    }
  }
  return (added, removed);
}

/// A short activity list for a run of tool steps. The sheet has the full run.
class ToolGroup extends StatelessWidget {
  const ToolGroup(this.tools, this.images, {super.key});

  final List<ChatItem> tools;
  final ChatImages images;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final indonesian =
        context.interfaceLanguage == InterfaceLanguage.indonesian;
    final label = tools.length == 1 && tools.first.name == 'screen'
        ? tools.first.text
        : groupLabel(tools, indonesian: indonesian);
    final pictures = {for (final tool in tools) ...toolImages(tool)}.toList();
    void openSteps() => _showSteps(context, label, tools);
    final visible = tools.take(3).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.uiText('Aktivitas', 'Activity'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: muted,
          ),
        ),
        const SizedBox(height: 4),
        for (var i = 0; i < visible.length; i++) ...[
          if (i != 0) const Divider(),
          _activityRow(context, visible[i], openSteps),
        ],
        if (visible.length < tools.length)
          TextButton(
            onPressed: openSteps,
            child: Text(
              context.uiText(
                'Lihat semua aktivitas (${tools.length})',
                'See all activity (${tools.length})',
              ),
            ),
          ),
        if (pictures.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final path in pictures.take(6))
                ChatAttachment(path, images, width: 280, whole: true),
            ],
          ),
        ],
      ],
    );
  }

  Widget _activityRow(BuildContext context, ChatItem tool, VoidCallback onTap) {
    final scheme = Theme.of(context).colorScheme;
    final summary = summarizeTool(tool.name, tool.text);
    final verb = context.uiText(summary.indonesianVerb, summary.verb);
    final title = tool.name == 'screen'
        ? tool.text
        : summary.target.isEmpty
        ? verb
        : '$verb ${summary.target}';
    final (added, removed) = _diffStat([tool]);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              Icon(
                _toolIcon(summary.kind),
                size: 17,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              if (added + removed > 0) ...[
                const SizedBox(width: 8),
                _DiffBadge(added, removed),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showSteps(BuildContext context, String title, List<ChatItem> tools) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: tools.length > 4 ? .7 : .5,
      minChildSize: .3,
      maxChildSize: .95,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close),
                ),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: tools.length,
              itemBuilder: (context, i) =>
                  _ToolStep(tools[i], last: i == tools.length - 1),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ToolStep extends StatefulWidget {
  const _ToolStep(this.tool, {required this.last});

  final ChatItem tool;
  final bool last;

  @override
  State<_ToolStep> createState() => _ToolStepState();
}

class _ToolStepState extends State<_ToolStep> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tool = widget.tool;
    final summary = summarizeTool(tool.name, tool.text);
    final screen = tool.name == 'screen';
    final (added, removed) = _diffStat([tool]);
    final hasDetail = _detail(tool).isNotEmpty;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The timeline: icon, then a thin line down to the next step.
          SizedBox(
            width: 30,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Icon(
                  _toolIcon(summary.kind),
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
                if (!widget.last)
                  Expanded(
                    child: Container(
                      width: 1.2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      color: scheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: hasDetail
                      ? () => setState(() => _open = !_open)
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: screen
                                      ? tool.text
                                      : context.uiText(
                                          summary.indonesianVerb,
                                          summary.verb,
                                        ),
                                  style: TextStyle(
                                    color: scheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (!screen && summary.target.isNotEmpty)
                                  TextSpan(
                                    text: '  ${summary.target}',
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                            maxLines: _open ? 4 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                        if (added + removed > 0) ...[
                          const SizedBox(width: 8),
                          _DiffBadge(added, removed),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_open)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _DetailBox(tool),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiffBadge extends StatelessWidget {
  const _DiffBadge(this.added, this.removed);

  final int added, removed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget half(String text, Color fg, Color bg, BorderRadius radius) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(color: bg, borderRadius: radius),
          child: Text(
            text,
            style: TextStyle(
              color: fg,
              fontFamily: 'monospace',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        half(
          '+$added',
          dark ? const Color(0xff5fd47e) : const Color(0xff1f7a3e),
          dark ? const Color(0xff16351f) : const Color(0xffdcf3e2),
          const BorderRadius.horizontal(left: Radius.circular(6)),
        ),
        half(
          '-$removed',
          dark ? const Color(0xffef6b7b) : const Color(0xffb52b39),
          dark ? const Color(0xff3a1820) : const Color(0xfff8dfe2),
          const BorderRadius.horizontal(right: Radius.circular(6)),
        ),
      ],
    );
  }
}

/// A tool's input and output: a diff for edits, the command and its output
/// for shell steps, the result for anything else.
List<(String, String)> _detail(ChatItem tool, {bool indonesian = true}) {
  if (tool.name == 'screen') {
    return tool.result.isEmpty ? const [] : [(' ', tool.result)];
  }
  Json args = const {};
  try {
    final value = jsonDecode(tool.text);
    if (value is Json) args = value;
  } on FormatException {
    // Plain-text input (Codex patches, scripts).
  }
  final lines = <(String, String)>[];
  void diff(Object? oldText, Object? newText) {
    if (oldText is! String || newText is! String) return;
    for (final l in const LineSplitter().convert(oldText)) {
      lines.add(('-', l));
    }
    for (final l in const LineSplitter().convert(newText)) {
      lines.add(('+', l));
    }
  }

  diff(
    args['old_string'] ?? args['oldString'],
    args['new_string'] ?? args['newString'],
  );
  for (final edit in objects(args['edits'])) {
    diff(
      edit['old_string'] ?? edit['oldText'],
      edit['new_string'] ?? edit['newText'],
    );
  }
  if (lines.isEmpty && args['content'] is String && tool.result.isEmpty) {
    for (final l
        in const LineSplitter().convert(args['content'] as String).take(40)) {
      lines.add(('+', l));
    }
  }
  if (tool.text.contains('*** Begin Patch')) {
    for (final l in const LineSplitter().convert(tool.text)) {
      if (l.startsWith('+') || l.startsWith('-')) {
        lines.add((l[0], l.substring(1)));
      }
    }
  }
  final summary = summarizeTool(tool.name, tool.text);
  if (lines.isEmpty && summary.kind == 'run') {
    final command = args['command'] ?? args['cmd'];
    lines.add(('\$', command is String ? command : summary.target));
  }
  if (tool.result.trim().isNotEmpty &&
      (summary.kind != 'edit' || lines.isEmpty)) {
    final out = const LineSplitter().convert(tool.result.trim());
    for (final l in out.take(60)) {
      lines.add((' ', l));
    }
    if (out.length > 60) {
      final more = out.length - 60;
      lines.add((
        ' ',
        indonesian ? '… $more baris lagi' : '… $more more lines',
      ));
    }
  }
  return lines;
}

/// The file a tool step works on, as the CLI gave it.
String _toolPath(ChatItem tool) {
  try {
    final value = jsonDecode(tool.text);
    if (value is Json) {
      for (final key in const [
        'file_path',
        'filePath',
        'path',
        'notebook_path',
        'file',
      ]) {
        if (value[key] case final String path when path.isNotEmpty) {
          return path;
        }
      }
    }
  } on FormatException {
    // Codex patches name their file inside.
  }
  return RegExp(
        r'\*\*\* (?:Update|Add|Delete) File: (.+)',
      ).firstMatch(tool.text)?[1]?.trim() ??
      '';
}

class _DetailBox extends StatelessWidget {
  const _DetailBox(this.tool);

  final ChatItem tool;

  @override
  Widget build(BuildContext context) {
    final lines = _detail(
      tool,
      indonesian: context.interfaceLanguage == InterfaceLanguage.indonesian,
    );
    final code = lines.where((l) => l.$1 != ' ').toList();
    final output = lines.where((l) => l.$1 == ' ').toList();
    if (code.isEmpty) return _plain(context, output);
    final summary = summarizeTool(tool.name, tool.text);
    final path = _toolPath(tool);
    final source = code.map((l) => l.$2).join('\n');
    final block = switch (code.first.$1) {
      r'$' => CodeBlock(source, language: 'shell', numbers: false),
      // A new file: its lines, numbered like an editor.
      _ when code.every((l) => l.$1 == '+') && summary.verb == 'Wrote' =>
        CodeBlock(source, language: languageOf(path)),
      _ => CodeBlock(
        source,
        language: languageOf(path),
        numbers: false,
        marks: [for (final l in code) l.$1],
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (path.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              path,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        block,
        if (output.isNotEmpty) ...[
          const SizedBox(height: 6),
          _plain(context, output),
        ],
      ],
    );
  }

  Widget _plain(BuildContext context, List<(String, String)> lines) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final add = dark ? const Color(0xff8fbf98) : const Color(0xff23754f);
    final del = dark ? const Color(0xffcf8a8a) : const Color(0xffb52b39);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 2, bottom: 4),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .6),
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text.rich(
          TextSpan(
            children: [
              for (final (mark, line) in lines)
                TextSpan(
                  text: '${mark == ' ' ? '' : '$mark '}$line\n',
                  style: TextStyle(
                    color: switch (mark) {
                      '+' => add,
                      '-' => del,
                      '\$' => scheme.onSurface,
                      _ => scheme.onSurfaceVariant,
                    },
                  ),
                ),
            ],
          ),
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}
