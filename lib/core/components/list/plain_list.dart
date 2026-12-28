import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The parts Work and GitHub are built from.

const rowTitle = TextStyle(
  fontSize: 15.5,
  height: 1.3,
  fontWeight: FontWeight.w600,
);

TextStyle rowDetail(BuildContext context) => TextStyle(
  fontSize: 13.5,
  height: 1.35,
  fontWeight: FontWeight.w400,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.count, this.top = 24});
  final String title;
  final int? count;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, top, 4, 4),
    child: Row(
      children: [
        Flexible(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    ),
  );
}

const pageTitle = TextStyle(
  fontSize: 19,
  height: 1.3,
  fontWeight: FontWeight.w700,
);

/// What a page is about, and which one, in the bar.
class TwoLineTitle extends StatelessWidget {
  const TwoLineTitle(this.title, this.under, {super.key});
  final String title, under;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      Text(
        under,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: rowDetail(context).copyWith(fontSize: 13),
      ),
    ],
  );
}

/// The one block of a page that stands out.
class BoxCard extends StatelessWidget {
  const BoxCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class ThinProgress extends StatelessWidget {
  const ThinProgress(this.value, {super.key, this.color = AppColors.busy});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(2),
    child: LinearProgressIndicator(
      value: value,
      minHeight: 4,
      color: color,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    ),
  );
}

/// An icon, what it is, how it stands, and something at the right.
class PlainRow extends StatelessWidget {
  const PlainRow({
    super.key,
    required this.leading,
    required this.title,
    this.titleStyle = rowTitle,
    this.titleLines = 2,
    this.code = '',
    this.state = '',
    this.stateColor,
    this.detail = '',
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
  });
  final Widget leading;
  final String title, code;
  final TextStyle titleStyle;
  final int titleLines;

  /// How it stands, in [stateColor], before [detail].
  final String state;
  final Color? stateColor;
  final String detail;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leading,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  maxLines: titleLines,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
                if (code.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      code,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                if (state.isNotEmpty || detail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      children: [
                        if (state.isNotEmpty)
                          TextSpan(
                            text: state,
                            style: TextStyle(
                              color: stateColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        if (state.isNotEmpty && detail.isNotEmpty)
                          const TextSpan(text: ' · '),
                        TextSpan(text: detail),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: rowDetail(context),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    ),
  );
}

/// Whole days since then.
int _daysAgo(DateTime at) {
  final now = DateTime.now();
  return DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
}

/// The clock today, "Yesterday", then the date.
String whenText(BuildContext context, int ms) {
  if (ms <= 0) return '';
  return _daysAgo(DateTime.fromMillisecondsSinceEpoch(ms)) <= 0
      ? clockText(context, ms)
      : dayText(context, ms);
}

String clockText(BuildContext context, int ms) {
  final at = DateTime.fromMillisecondsSinceEpoch(ms);
  final minute = at.minute.toString().padLeft(2, '0');
  return context.uiText('${at.hour}.$minute', '${at.hour}:$minute');
}

/// "Today", "Yesterday", then the date.
String dayText(BuildContext context, int ms) {
  final at = DateTime.fromMillisecondsSinceEpoch(ms);
  final days = _daysAgo(at);
  final l = context.interfaceLanguage;
  if (days <= 0) return l.text('Hari ini', 'Today');
  if (days == 1) return l.text('Kemarin', 'Yesterday');
  final month = l
      .text(
        'Jan Feb Mar Apr Mei Jun Jul Agu Sep Okt Nov Des',
        'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec',
      )
      .split(' ')[at.month - 1];
  return at.year == DateTime.now().year
      ? '${at.day} $month'
      : '${at.day} $month ${at.year}';
}
