import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/components/table/markdown_table.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

const bodyText = TextStyle(fontSize: 15, height: 1.45);

/// How a pull request stands, in the words of its list row and its page.
(IconData, Color, String) pullLook(BuildContext context, GithubRow r) {
  final l = context.interfaceLanguage;
  final muted = Theme.of(context).colorScheme.onSurfaceVariant;
  Color ink(Color c) => AppColors.ink(context, c);
  if (r.state == 'merged') {
    return (Icons.merge, ink(AppColors.done), l.text('Digabung', 'Merged'));
  }
  if (!r.open) return (Icons.block, muted, l.text('Ditutup', 'Closed'));
  if (r.draft) return (Icons.edit_outlined, muted, l.text('Draf', 'Draft'));
  if (r.needsReview) {
    return (
      Icons.rate_review_outlined,
      ink(AppColors.ask),
      l.text('Menunggu review kamu', 'Waiting for your review'),
    );
  }
  if (r.review == 'changes') {
    return (
      Icons.build_outlined,
      ink(r.mine ? AppColors.ask : muted),
      l.text('Perlu diperbaiki', 'Changes asked for'),
    );
  }
  if (r.conflicts ?? false) {
    return (
      Icons.call_split,
      ink(AppColors.qa),
      l.text('Bentrok, perlu dirapikan', 'Has conflicts to sort out'),
    );
  }
  if (r.checks == 'fail') {
    return (
      Icons.highlight_off,
      ink(AppColors.qa),
      l.text('Tes gagal', 'Tests failed'),
    );
  }
  if (r.checks == 'wait') {
    return (
      Icons.autorenew,
      ink(AppColors.busy),
      l.text('Tes masih berjalan', 'Tests are running'),
    );
  }
  if (r.ready) {
    return (
      Icons.check_circle_outline,
      ink(AppColors.done),
      l.text('Siap digabung', 'Ready to merge'),
    );
  }
  return r.review == 'needed'
      ? (
          Icons.schedule,
          muted,
          l.text('Menunggu review', 'Waiting for a review'),
        )
      : (Icons.merge, muted, l.text('Terbuka', 'Open'));
}

/// The owner is "you", everybody else their account.
String whoText(BuildContext context, String author, {required bool mine}) =>
    mine ? context.uiText('kamu', 'you') : author;

/// The first letter of an account on a colour of its own.
class Face extends StatelessWidget {
  const Face(this.name, {super.key});
  final String name;

  static const _colors = [
    Color(0xffc9b38a),
    Color(0xffb9a3c9),
    Color(0xff9fb9c9),
    Color(0xffa3c3ae),
    Color(0xffcfa79b),
    Color(0xffb0b4cf),
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CircleAvatar(
      radius: 15,
      backgroundColor:
          _colors[name.codeUnits.fold(0, (a, b) => a + b) % _colors.length],
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Color(0xff14181d),
        ),
      ),
    ),
  );
}

/// What somebody wrote. Pictures are named, not fetched: the text is from
/// anybody on GitHub.
class GithubText extends StatelessWidget {
  const GithubText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    TextStyle head(double size) =>
        bodyText.copyWith(fontSize: size, fontWeight: FontWeight.w700);
    final style = MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: bodyText,
      listBullet: bodyText,
      h1: head(18),
      h2: head(17),
      h3: head(16),
      code: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        backgroundColor: scheme.surfaceContainerHighest,
      ),
      blockquote: bodyText.copyWith(color: scheme.onSurfaceVariant),
      blockquoteDecoration: quoteDecoration(scheme),
      blockquotePadding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      // [MarkdownCodeBuilder] draws the box itself.
      codeblockPadding: EdgeInsets.zero,
      codeblockDecoration: const BoxDecoration(),
      tableBody: bodyText.copyWith(fontSize: 14, height: 1.4),
    );
    Widget picture(Uri uri, String? title, String? alt) => Text(
      alt == null || alt.isEmpty
          ? context.uiText('[gambar]', '[picture]')
          : context.uiText('[gambar: $alt]', '[picture: $alt]'),
      style: rowDetail(context),
    );
    return MarkdownBody(
      data: text,
      softLineBreak: true,
      blockSyntaxes: MarkdownTables.syntaxes,
      builders: {
        'pre': MarkdownCodeBuilder(),
        ...MarkdownTables.builder(style, image: picture),
      },
      imageBuilder: picture,
      styleSheet: style,
    );
  }
}

/// Who said it, when, and what.
class SaidRow extends StatelessWidget {
  const SaidRow({
    super.key,
    required this.author,
    required this.mine,
    required this.at,
    required this.text,
    this.note = '',
    this.noteColor,
    this.above,
    this.below,
  });

  SaidRow.of(GithubComment c, {Key? key, Widget? above, Widget? below})
    : this(
        key: key,
        author: c.author,
        mine: c.mine,
        at: c.at,
        text: c.body,
        above: above,
        below: below,
      );

  final String author, text;
  final bool mine;
  final int at;

  /// Beside the name: what this did besides saying something.
  final String note;
  final Color? noteColor;
  final Widget? above, below;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Face(author),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: mine ? context.uiText('Kamu', 'You') : author,
                            style: rowTitle.copyWith(fontSize: 14.5),
                          ),
                          if (note.isNotEmpty)
                            TextSpan(
                              text: '  $note',
                              style: rowDetail(context).copyWith(
                                color: noteColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(whenText(context, at), style: rowDetail(context)),
                ],
              ),
              if (above != null || text.isNotEmpty) const SizedBox(height: 4),
              ?above,
              if (text.isNotEmpty) GithubText(text),
              ?below,
            ],
          ),
        ),
      ],
    ),
  );
}

/// "Copy link", for what the phone does not show.
class LinkMenu extends StatelessWidget {
  const LinkMenu({super.key, required this.url, this.more = const []});
  final String url;
  final List<(String, VoidCallback)> more;

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    tooltip: context.uiText('Pilihan lain', 'More options'),
    onSelected: (run) => run(),
    itemBuilder: (_) => [
      for (final (label, run) in more)
        PopupMenuItem(value: run, child: Text(label)),
      PopupMenuItem(
        value: () async {
          await Clipboard.setData(ClipboardData(text: url));
          if (context.mounted) {
            tell(context, context.uiText('Tautan disalin', 'Link copied'));
          }
        },
        child: Text(context.uiText('Salin tautan', 'Copy link')),
      ),
    ],
  );
}

void tell(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
