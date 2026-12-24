import 'package:flutter/material.dart';

import '../../../../l10n/interface_language.dart';
import '../../../../theme/terminal_theme.dart';
import '../../controllers/screen_reader.dart';

/// The CLI's menu as a card: a permission prompt as an approval card, any
/// other menu (the `/model` picker, a question) as a list. Each tap moves the
/// CLI's own cursor and presses Enter: the owner still makes every choice.
class MenuCard extends StatelessWidget {
  const MenuCard({
    super.key,
    required this.menu,
    required this.agentName,
    required this.asking,
    required this.detail,
    required this.onChoose,
    required this.onKey,
    this.enabled = true,
    this.desktopApproval = false,
    this.maxHeight,
  });

  final ScreenMenu menu;
  final String agentName, detail;
  final bool asking;
  final bool enabled;
  final bool desktopApproval;
  final double? maxHeight;
  final void Function(int index) onChoose;

  /// Types keys into the CLI: Esc to close a picker, ←/→ for effort.
  final void Function(String data) onKey;

  @override
  Widget build(BuildContext context) {
    final permission = menu.permission;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: maxHeight ?? MediaQuery.sizeOf(context).height * .6,
      ),
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border.all(
          color: permission != null || asking
              ? JarwoColors.ask.withValues(alpha: .55)
              : Theme.of(context).colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(desktopApproval ? 16 : 22),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: permission != null
            ? _approval(context, permission)
            : _picker(context),
      ),
    );
  }

  Widget _approval(BuildContext context, List<Permission> permission) {
    final scheme = Theme.of(context).colorScheme;
    final command = menu.command.isNotEmpty ? menu.command : detail;
    final tool = menu.tool.isNotEmpty
        ? menu.tool
        : (command.isEmpty ? '' : 'Shell');
    // Allow first, then always, then deny: the CLI's order may differ.
    final order = [
      for (final kind in Permission.values)
        for (var i = 0; i < permission.length; i++)
          if (permission[i] == kind) i,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (desktopApproval) ...[
          Text(
            context.uiText('Izin dari PC', 'Permission from PC'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).brightness == Brightness.dark
                  ? JarwoColors.ask
                  : const Color(0xff805c0d),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: JarwoColors.ask.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.terminal_rounded,
                size: 20,
                color: JarwoColors.ask,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    command.isNotEmpty
                        ? context.uiText(
                            'Izinkan menjalankan perintah?',
                            'Allow this command?',
                          )
                        : menu.question.isNotEmpty
                        ? menu.question
                        : context.uiText(
                            '$agentName minta izin',
                            '$agentName is asking for permission',
                          ),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    tool.isEmpty ? agentName : '$agentName · $tool',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (command.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              command,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            ),
          ),
        ],
        if (menu.reason.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            menu.reason,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 12),
        if (desktopApproval && order.length == 2)
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide =
                  constraints.maxWidth >=
                  224 * MediaQuery.textScalerOf(context).scale(1);
              final width = sideBySide
                  ? (constraints.maxWidth - 8) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final i in order)
                    SizedBox(
                      width: width,
                      child: _answer(context, permission[i], i),
                    ),
                ],
              );
            },
          )
        else
          for (final i in order)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _answer(context, permission[i], i),
            ),
      ],
    );
  }

  Widget _answer(BuildContext context, Permission kind, int i) {
    final option = menu.options[i];
    final scope = RegExp(
      r'\bfor\s+(.+?)(?:\s+commands?\b|\s+in\b|$)',
      caseSensitive: false,
    ).firstMatch(option)?[1];
    final label = switch (kind) {
      Permission.allow => context.uiText('Izinkan', 'Allow'),
      Permission.always => context.uiText('Selalu izinkan', 'Always allow'),
      Permission.deny =>
        RegExp(
              r'tell|differently|instead',
              caseSensitive: false,
            ).hasMatch(option)
            ? context.uiText(
                'Tolak dan beri arahan…',
                'Deny and give feedback…',
              )
            : context.uiText('Tolak', 'Deny'),
    };
    final child = Row(
      children: [
        Expanded(
          child: Text(
            label,
            textAlign: desktopApproval ? TextAlign.center : TextAlign.start,
            style: _answerText,
          ),
        ),
        if (kind == Permission.always && scope != null)
          Flexible(
            child: Text(
              scope,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
      ],
    );
    final action = enabled ? () => onChoose(i) : null;
    final style = desktopApproval
        ? _answerStyle.copyWith(
            minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          )
        : _answerStyle;
    final button = switch (kind) {
      Permission.allow => FilledButton(
        onPressed: action,
        style: style,
        child: child,
      ),
      Permission.always => FilledButton.tonal(
        onPressed: action,
        style: style,
        child: child,
      ),
      Permission.deny when desktopApproval => OutlinedButton(
        onPressed: action,
        style: style,
        child: child,
      ),
      Permission.deny => TextButton(
        onPressed: action,
        style: style,
        child: child,
      ),
    };
    return Tooltip(message: option, child: button);
  }

  Widget _picker(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final model = RegExp(
      r'model',
      caseSensitive: false,
    ).hasMatch(menu.question);
    // A picker marks what is in use with ✔ (Claude) or ✓ (Pi); the cursor is
    // only where it is.
    final current = menu.options.indexWhere(_inUse.hasMatch);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: context.uiText('Tutup (Esc)', 'Close (Esc)'),
              visualDensity: VisualDensity.compact,
              onPressed: () => onKey('\x1b'),
              icon: const Icon(Icons.close, size: 20),
            ),
            Expanded(
              child: Text(
                model
                    ? context.uiText('Pilih model', 'Choose a model')
                    : menu.question.isNotEmpty
                    ? menu.question
                    : context.uiText(
                        'Pilih di $agentName',
                        'Choose an option in $agentName',
                      ),
                textAlign: menu.question.contains('\n')
                    ? TextAlign.start
                    : TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
        if (menu.reason.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            menu.reason,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 8),
        if (menu.search case final search?) ...[
          _Search(search, total: menu.total, onKey: onKey),
          const SizedBox(height: 8),
        ],
        Material(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < menu.options.length; i++) ...[
                if (i > 0) Divider(height: 1, color: scheme.surfaceContainer),
                _OptionRow(
                  menu.options[i],
                  number: menu.keys == null && menu.numbered ? i + 1 : null,
                  // Ticked options carry their own box.
                  checked:
                      !menu.multiple &&
                      (current >= 0 ? i == current : i == menu.selected),
                  onTap: () => onChoose(i),
                ),
              ],
            ],
          ),
        ),
        if (menu.effort.isNotEmpty) ...[
          const SizedBox(height: 14),
          _Effort(menu.effort, onKey: onKey),
        ],
      ],
    );
  }

  static final _inUse = RegExp('[✔✓]');

  // Size and weight only: the family comes from the theme's labelLarge.
  static const _answerText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  static final _answerStyle = ButtonStyle(
    alignment: Alignment.centerLeft,
    minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    ),
  );
}

/// One option: its name (and a badge from its parentheses), then the
/// description the CLI gives after `·` or a wide gap.
class _OptionRow extends StatelessWidget {
  const _OptionRow(
    this.option, {
    required this.number,
    required this.checked,
    required this.onTap,
  });

  final String option;
  final int? number;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clean = option.replaceAll(MenuCard._inUse, '').trim();
    final parts = clean.split(RegExp(r'\s+·\s+|\s{2,}'));
    var name = parts.first;
    final badge = RegExp(r'\(([^)]+)\)$').firstMatch(name)?[1];
    if (badge != null) name = name.substring(0, name.lastIndexOf('(')).trim();
    final description = parts.skip(1).join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        number == null ? name : '$number. $name',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: scheme.outlineVariant),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        description,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (checked) Icon(Icons.check, size: 20, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

/// The list's own filter (Pi's `> `): what is typed here is typed into the
/// CLI, which narrows the list it shows.
class _Search extends StatefulWidget {
  const _Search(this.shown, {required this.total, required this.onKey});

  /// The filter as the screen shows it.
  final String shown;
  final int total;
  final void Function(String data) onKey;

  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  late final _field = TextEditingController(text: widget.shown);

  /// What this field has typed into the CLI so far.
  late String _typed = widget.shown;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _changed(String value) {
    var same = 0;
    while (same < value.length &&
        same < _typed.length &&
        value[same] == _typed[same]) {
      same++;
    }
    // Erase back to what both share, then type the rest.
    widget.onKey('\x7f' * (_typed.length - same) + value.substring(same));
    _typed = value;
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _field,
    onChanged: _changed,
    autocorrect: false,
    enableSuggestions: false,
    decoration: InputDecoration(
      isDense: true,
      hintText: widget.total > 0
          ? context.uiText(
              'Cari di ${widget.total} model…',
              'Search ${widget.total} models…',
            )
          : context.uiText('Cari…', 'Search…'),
      prefixIcon: const Icon(Icons.search, size: 20),
    ),
  );
}

/// Low · Medium · High · Max; the CLI moves one step per ←/→.
class _Effort extends StatelessWidget {
  const _Effort(this.current, {required this.onKey});

  final String current;
  final void Function(String data) onKey;

  static const _levels = ['Low', 'Medium', 'High', 'Max'];
  static const _indonesianLevels = ['Rendah', 'Sedang', 'Tinggi', 'Maks'];

  @override
  Widget build(BuildContext context) {
    final at = _levels.indexWhere(
      (l) => l.toLowerCase() == current.toLowerCase(),
    );
    return Row(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, right: 12),
          child: Text(
            context.uiText('Upaya', 'Effort'),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              padding: WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 4),
              ),
            ),
            segments: [
              for (var i = 0; i < _levels.length; i++)
                ButtonSegment(
                  value: i,
                  // "Medium" broke over two lines on a phone.
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      context.uiText(_indonesianLevels[i], _levels[i]),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
            ],
            selected: {if (at >= 0) at},
            emptySelectionAllowed: true,
            onSelectionChanged: (picked) {
              if (picked.isEmpty || at < 0) return;
              final steps = picked.first - at;
              onKey(steps > 0 ? '\x1b[C' * steps : '\x1b[D' * -steps);
            },
          ),
        ),
      ],
    );
  }
}
