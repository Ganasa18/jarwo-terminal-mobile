import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// "+34 −6" in their colours.
List<InlineSpan> countSpans(BuildContext context, int add, int del) => [
  TextSpan(
    text: '+$add',
    style: TextStyle(
      color: AppColors.ink(context, AppColors.done),
      fontWeight: FontWeight.w500,
    ),
  ),
  const TextSpan(text: ' '),
  TextSpan(
    text: '−$del',
    style: TextStyle(
      color: AppColors.ink(context, AppColors.qa),
      fontWeight: FontWeight.w500,
    ),
  ),
];

/// A title over small text that may hold coloured parts.
class LeafRow extends StatelessWidget {
  const LeafRow({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.color,
  });
  final IconData icon;
  final Color? color;
  final String title;
  final List<InlineSpan> detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: color ?? muted),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: rowTitle),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(children: detail),
                    style: rowDetail(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 20, color: muted),
          ],
        ),
      ),
    );
  }
}

/// The changed files, each opening its changes.
class FileRows extends StatelessWidget {
  const FileRows({
    super.key,
    required this.files,
    required this.onOpen,
    this.comments = const {},
  });
  final List<PatchFile> files;
  final ValueChanged<int> onOpen;

  /// How many comments a path has.
  final Map<String, int> comments;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    return Column(
      children: [
        for (final (i, f) in files.indexed)
          LeafRow(
            icon: switch (f.status) {
              'added' => Icons.note_add_outlined,
              'removed' => Icons.delete_outline,
              'renamed' => Icons.drive_file_move_outline,
              _ => Icons.description_outlined,
            },
            title: f.name,
            detail: [
              if (f.folder.isNotEmpty) TextSpan(text: '${f.folder} · '),
              ...countSpans(context, f.add, f.del),
              if (comments[f.path] case final n?)
                TextSpan(
                  text: l.text(
                    ' · $n komentar',
                    n == 1 ? ' · 1 comment' : ' · $n comments',
                  ),
                ),
            ],
            onTap: () => onOpen(i),
          ),
      ],
    );
  }
}
