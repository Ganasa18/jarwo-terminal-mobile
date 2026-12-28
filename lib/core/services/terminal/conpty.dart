import 'dart:math';

/// Buddy relays Windows ConPTY output, which repaints by absolute cursor
/// position and scrolls by newline at its own bottom row. The phone has to
/// emulate the same number of rows, yet the protocol never states the PTY
/// size, so it is read back from the stream.
final _cursorRow = RegExp(r'\x1b\[(\d+);\d+H');

/// ConPTY's first paint blanks every row (`ESC[K CR LF` per row) and homes.
final _initialClear = RegExp(r'((?:\x1b\[K\r\n)+)\x1b\[K\x1b\[H');

/// `CSI > 4 ; 2 m` (modifyOtherKeys) and kin: xterm.dart drops the prefix and
/// runs them as SGR, so Claude Code's would underline and dim everything.
final _privateSgr = RegExp(r'\x1b\[[<=>][\d;:]*m');

/// SGR with colon sub-parameters (`38:2::r:g:b`, `4:3`), which xterm.dart
/// reads as one run of digits.
final _colonSgr = RegExp(r'\x1b\[([\d;]*:[\d;:]*)m');

/// [data] with the sequences xterm.dart misreads removed or rewritten.
String terminalSafe(String data) =>
    data.replaceAll(_privateSgr, '').replaceAllMapped(_colonSgr, (m) {
      final params = [
        for (final group in m[1]!.split(';')) ?_semicolonSgr(group),
      ].join(';');
      return params.isEmpty ? '' : '\x1b[${params}m';
    });

String? _semicolonSgr(String group) {
  if (!group.contains(':')) return group;
  final parts = group.split(':');
  final numbers = parts.skip(1).where((p) => p.isNotEmpty).toList();
  return switch (parts.first) {
    '38' || '48' when parts[1] == '2' && numbers.length >= 4 =>
      '${parts.first};2;${numbers.sublist(numbers.length - 3).join(';')}',
    '38' || '48' when parts[1] == '5' && numbers.length >= 2 =>
      '${parts.first};5;${numbers.last}',
    '4' => parts[1] == '0' ? '24' : '4',
    _ => null,
  };
}

/// Lowest row count consistent with [data], or null when it gives no hint.
int? conptyRows(String data) {
  var rows = 0;
  for (final m in _cursorRow.allMatches(data)) {
    rows = max(rows, int.parse(m[1]!));
  }
  final clear = _initialClear.firstMatch(data);
  if (clear != null) {
    rows = max(rows, '\r\n'.allMatches(clear[1]!).length + 1);
  }
  return rows == 0 ? null : min(rows, 200);
}

/// [data] typed with Ctrl and/or Alt held: Ctrl turns a letter or one of
/// `@[\]^_ ?` into its control byte, Alt prefixes Esc. Anything Ctrl cannot
/// change (arrows, several characters) is sent unchanged apart from Alt.
String withModifiers(String data, {bool ctrl = false, bool alt = false}) {
  var out = data;
  if (ctrl && data.length == 1) {
    final c = data.toUpperCase().codeUnitAt(0);
    if (c >= 0x40 && c <= 0x5f) {
      out = String.fromCharCode(c - 0x40);
    } else if (c == 0x20) {
      out = '\x00';
    } else if (c == 0x3f) {
      out = '\x7f';
    }
  }
  return alt ? '\x1b$out' : out;
}
