import 'dart:math';

/// Pi's approval gate (`~/.pi/agent/extensions/approval-gate.ts`) draws
///
///     Approve bash?
///     5 lines                 (`Lines 1-18/40` once it scrolls)
///     ────────────
///     Allow tool: bash? … the request or the diff …
///     ────────────
///     ↑/↓ scroll • … • y/Enter approve • n/Esc reject
///
/// The help line is cut at the PTY's width (80 columns from the phone)
/// before `n/Esc reject`, so the gate is known by its frame instead.
final _title = RegExp(r'^Approve (\S+)\?$');
final _count = RegExp(r'^(\d+ lines|Lines \d+-\d+/\d+)$');
final _rule = RegExp(r'^─{10,}$');

/// The open gate's question and the index of its closing rule.
({String question, int end})? piGate(List<String> visible) {
  for (var i = visible.length - 4; i >= max(0, visible.length - 40); i--) {
    final title = visible[i].trim();
    if (!_title.hasMatch(title) ||
        !_count.hasMatch(visible[i + 1].trim()) ||
        !_rule.hasMatch(visible[i + 2].trim())) {
      continue;
    }
    for (var end = i + 3; end < visible.length - 1; end++) {
      if (!_rule.hasMatch(visible[end].trim())) continue;
      return visible[end + 1].trim().startsWith('↑/↓ scroll')
          ? (question: title, end: end)
          : null;
    }
    return null;
  }
  return null;
}
