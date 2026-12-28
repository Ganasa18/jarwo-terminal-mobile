import 'package:flutter/material.dart';

import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/screen_reader.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/ask_card.dart';

/// The CLI's menu in the message box: a permission or a folder to trust as
/// buttons, any other menu (the `/model` picker, a question) as a list. Each
/// tap moves the CLI's own cursor and presses Enter: the owner still makes
/// every choice.
class MenuCard extends StatelessWidget {
  const MenuCard({
    super.key,
    required this.menu,
    required this.agentName,
    required this.detail,
    required this.onChoose,
    this.onKey,
    this.folder = '',
    this.enabled = true,
    this.maxHeight,
  });

  final ScreenMenu menu;

  /// [detail]: the command Buddy knows of; [folder]: the session's.
  final String agentName, detail, folder;
  final bool enabled;
  final double? maxHeight;
  final void Function(int index) onChoose;

  /// Types keys into the CLI: Esc to close, ←/→ for effort. Null for a
  /// request that is answered over the PC's hook, not on the CLI's screen.
  final void Function(String data)? onKey;

  VoidCallback? get _close => onKey == null ? null : () => onKey!('\x1b');
  VoidCallback? _tap(int i) => enabled ? () => onChoose(i) : null;

  @override
  Widget build(BuildContext context) {
    final permission = menu.permission;
    if (permission == null) return _picker(context);
    final trust =
        menu.options.length == 2 &&
        RegExp(
          r'\btrust\b',
          caseSensitive: false,
        ).hasMatch([menu.question, ...menu.options].join(' '));
    return trust ? _trust(context, permission) : _approval(context, permission);
  }

  Widget _trust(BuildContext context, List<Permission> permission) {
    final shown = RegExp(
      r'(?:^|\s)([A-Za-z]:\\.*|[~/]\S.*)$',
    ).firstMatch(menu.question)?[1];
    final path = shown ?? folder;
    return AskCard(
      title: context.uiText('Percayai folder ini?', 'Trust this folder?'),
      maxHeight: maxHeight,
      foot: AskButtons(
        no: (
          context.uiText('Tidak, keluar', 'No, exit'),
          _tap(permission.indexOf(Permission.deny)),
        ),
        yes: (
          context.uiText('Percayai', 'Trust'),
          _tap(permission.indexOf(Permission.allow)),
        ),
      ),
      children: [
        if (path.isNotEmpty) AskText(path, mono: true),
        AskText(
          context.uiText(
            '$agentName akan bisa membaca, mengubah, dan menjalankan file di dalamnya.',
            '$agentName will be able to read, edit and run the files in it.',
          ),
        ),
      ],
    );
  }

  Widget _approval(BuildContext context, List<Permission> permission) {
    final scheme = Theme.of(context).colorScheme;
    final command = menu.command.isNotEmpty ? menu.command : detail;
    final shell =
        command.isNotEmpty &&
        RegExp(
          r'^(?:$|bash|shell|powershell|exec)',
          caseSensitive: false,
        ).hasMatch(menu.tool);
    final allow = permission.indexOf(Permission.allow);
    final deny = permission.indexOf(Permission.deny);
    return AskCard(
      title: shell
          ? context.uiText('Izinkan perintah ini?', 'Allow this command?')
          : menu.question == 'Do you want to proceed?'
          ? context.uiText('Izinkan ini?', 'Allow this?')
          : menu.question.isNotEmpty
          ? menu.question
          : menu.tool.isNotEmpty
          ? context.uiText('Izinkan ${menu.tool}?', 'Allow ${menu.tool}?')
          : context.uiText(
              '$agentName minta izin',
              '$agentName is asking for permission',
            ),
      onClose: _close,
      maxHeight: maxHeight,
      foot: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AskButtons(
            no: (context.uiText('Tolak', 'Deny'), _tap(deny)),
            yes: (context.uiText('Izinkan', 'Allow'), _tap(allow)),
          ),
          // Quiet, so that it is not tapped by mistake.
          for (var i = 0; i < permission.length; i++)
            if (i != allow && i != deny)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                  onPressed: _tap(i),
                  child: Text(
                    _other(context, permission[i], menu.options[i]),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
        ],
      ),
      children: [
        if (command.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              command,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
        if (menu.reason.isNotEmpty) AskText(menu.reason),
      ],
    );
  }

  /// The answers beside plain yes and no, with what they reach.
  String _other(BuildContext context, Permission kind, String option) {
    // What reaches further than the tool asked about is said in full.
    if (kind != Permission.always ||
        RegExp(r'\b(?:switch to|access to)\b').hasMatch(option)) {
      return option;
    }
    if (RegExp(r'\bsession\b', caseSensitive: false).hasMatch(option)) {
      return context.uiText(
        'Izinkan selama sesi ini',
        'Allow for this session',
      );
    }
    final scope = RegExp(
      r'\bfor\s+(.+?)(?:\s+commands?\b|\s+in\b|$)',
      caseSensitive: false,
    ).firstMatch(option)?[1];
    return scope == null
        ? option
        : context.uiText('Selalu izinkan $scope', 'Always allow $scope');
  }

  Widget _picker(BuildContext context) {
    final [title, ...about] = menu.question.split('\n');
    final model = RegExp(
      r'^(?:select|choose|switch)\b.*\bmodel',
      caseSensitive: false,
    ).hasMatch(title);
    final options = [
      for (final (i, text) in menu.options.indexed)
        // The message box takes an answer in the owner's words, and the
        // button below sends the ticked ones.
        if (!menu.isTyped(i) &&
            text != 'Chat about this' &&
            !(menu.multiple && text == 'Submit'))
          (i, _Option(text)),
    ];
    // A picker marks what is in use with ✔ (Claude) or ✓ (Pi); the cursor is
    // only where it is.
    final inUse = options.where((o) => o.$2.current).firstOrNull?.$1;
    final ticked = options.where((o) => o.$2.ticked ?? false).length;
    final submit = menu.multiple ? menu.options.indexOf('Submit') : -1;
    return AskCard(
      title: model
          ? context.uiText('Pilih model', 'Choose a model')
          : title == 'Review your answers'
          ? context.uiText('Periksa jawabanmu', 'Check your answers')
          : title.isNotEmpty
          ? title
          : context.uiText(
              'Pilih di $agentName',
              'Choose an option in $agentName',
            ),
      onClose: _close,
      maxHeight: maxHeight,
      foot: submit < 0
          ? null
          : AskButtons(
              yes: (
                ticked == 0
                    ? context.uiText('Kirim', 'Send')
                    : context.uiText(
                        'Kirim $ticked pilihan',
                        'Send $ticked ${ticked == 1 ? 'choice' : 'choices'}',
                      ),
                ticked == 0 ? null : _tap(submit),
              ),
            ),
      children: [
        if (about.isNotEmpty) AskText(about.join('\n')),
        if (menu.reason.isNotEmpty) AskText(menu.reason),
        if (menu.search case final search?)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _Search(search, total: menu.total, onKey: onKey ?? (_) {}),
          ),
        for (final (n, (i, option)) in options.indexed)
          AskRow(
            name: switch (option.name) {
              'Submit answers' => context.uiText(
                'Kirim jawaban',
                'Send answers',
              ),
              'Cancel' => context.uiText('Batal', 'Cancel'),
              final name => name,
            },
            about: option.about,
            tag: option.current
                ? context.uiText('dipakai', 'in use')
                : option.tag.toLowerCase() == 'recommended'
                ? context.uiText('disarankan', 'recommended')
                : option.tag,
            number: menu.keys == null && menu.numbered ? n + 1 : null,
            ticked: menu.multiple ? option.ticked ?? false : null,
            on: !menu.multiple && i == (inUse ?? menu.selected),
            onTap: _tap(i),
          ),
        if (menu.effort.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _Effort(menu.effort, onKey: onKey ?? (_) {}),
          ),
      ],
    );
  }
}

/// An option's text taken apart: `☑ Name (tag) ✔ · what it means`.
class _Option {
  factory _Option(String text) {
    final ticked = text.startsWith('☑')
        ? true
        : text.startsWith('☐')
        ? false
        : null;
    if (ticked != null) text = text.substring(1);
    final parts = text
        .replaceAll(_mark, '  ')
        .trim()
        .split(RegExp(r'\s+·\s+|\s{2,}'));
    var name = parts.first;
    final tag = RegExp(r'\(([^)]+)\)$').firstMatch(name)?[1] ?? '';
    if (tag.isNotEmpty) name = name.substring(0, name.lastIndexOf('(')).trim();
    return _Option._(
      name,
      parts.skip(1).join(' · '),
      tag,
      ticked,
      _mark.hasMatch(text) || tag.toLowerCase() == 'current',
    );
  }

  const _Option._(this.name, this.about, this.tag, this.ticked, this.current);

  final String name, about, tag;
  final bool? ticked;
  final bool current;

  static final _mark = RegExp('[✔✓]');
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
