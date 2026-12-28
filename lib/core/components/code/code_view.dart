import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// A markdown quote (`> …`): an accent bar on the left over a quiet card.
/// flutter_markdown's own is light blue in both themes, which hides the
/// muted text drawn on it.
BoxDecoration quoteDecoration(ColorScheme scheme) => BoxDecoration(
  color: scheme.surfaceContainerHigh,
  border: Border(left: BorderSide(color: scheme.primary, width: 3)),
  borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
);

/// Colors for code, like Claude Code's file view: One Dark at night,
/// GitHub's palette by day.
class CodeColors {
  const CodeColors({
    required this.plain,
    required this.keyword,
    required this.string,
    required this.number,
    required this.comment,
    required this.type,
    required this.function,
    required this.gutter,
    required this.background,
    required this.added,
    required this.removed,
  });

  final Color plain, keyword, string, number, comment, type, function;
  final Color gutter, background, added, removed;

  static CodeColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const dark = CodeColors(
    plain: Color(0xffd7dae0),
    keyword: Color(0xffc678dd),
    string: Color(0xff98c379),
    number: Color(0xffd19a66),
    comment: Color(0xff8b919c),
    type: Color(0xffe5c07b),
    function: Color(0xff61afef),
    gutter: Color(0xff6b717c),
    background: Color(0xff1e1f23),
    added: Color(0x3326a148),
    removed: Color(0x33e5484d),
  );

  static const light = CodeColors(
    plain: Color(0xff24292f),
    keyword: Color(0xffcf222e),
    string: Color(0xff0a3069),
    number: Color(0xff0550ae),
    comment: Color(0xff6e7781),
    type: Color(0xff953800),
    function: Color(0xff8250df),
    gutter: Color(0xff8c959f),
    background: Color(0xfff6f8fa),
    added: Color(0x3326a148),
    removed: Color(0x33e5484d),
  );
}

/// `lib/a.dart` → `dart`; the language only changes which words are
/// keywords and how comments start.
String languageOf(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0) return '';
  return switch (path.substring(dot + 1).toLowerCase()) {
    'dart' => 'dart',
    'rs' => 'rust',
    'py' => 'python',
    'js' || 'mjs' || 'cjs' || 'jsx' => 'js',
    'ts' || 'tsx' => 'ts',
    'kt' || 'kts' => 'kotlin',
    'java' => 'java',
    'go' => 'go',
    'sh' || 'bash' || 'zsh' => 'shell',
    'ps1' || 'psm1' => 'powershell',
    'yaml' || 'yml' || 'toml' => 'yaml',
    'json' => 'json',
    'css' || 'scss' => 'css',
    'html' || 'xml' || 'svg' => 'html',
    'c' || 'h' || 'cpp' || 'hpp' || 'cc' || 'cs' => 'c',
    'md' => 'markdown',
    final other => other,
  };
}

const _keywords = {
  // Shared by most C-like languages.
  'if', 'else', 'for', 'while', 'do', 'switch', 'case', 'default', 'break',
  'continue', 'return', 'try', 'catch', 'finally', 'throw', 'new', 'class',
  'enum', 'extends', 'implements', 'import', 'export', 'from', 'as', 'in',
  'is', 'const', 'final', 'static', 'var', 'let', 'void', 'null', 'true',
  'false', 'this', 'super', 'async', 'await', 'yield', 'public', 'private',
  'protected', 'abstract', 'interface', 'override', 'typeof', 'instanceof',
  'function', 'package', 'with', 'late', 'required', 'mixin', 'part',
  'library', 'show', 'hide', 'typedef', 'extension', 'sealed', 'get', 'set',
  'operator', 'factory', 'external', 'assert', 'rethrow', 'on',
  // Rust
  'fn', 'pub', 'mut', 'impl', 'struct', 'trait', 'use', 'mod', 'crate',
  'self', 'Self', 'match', 'loop', 'where', 'ref', 'move', 'unsafe', 'dyn',
  'type', 'Some', 'None', 'Ok', 'Err',
  // Python, Go, Kotlin, shell
  'def', 'lambda', 'pass', 'raise', 'elif', 'except', 'not', 'and', 'or',
  'True', 'False', 'global', 'func', 'go', 'defer', 'chan', 'map', 'range',
  'val', 'fun', 'object', 'when', 'then', 'fi', 'done', 'esac', 'echo',
  'local', 'param',
};

/// Lower-case types, colored like `String` and `Vec`.
const _builtinTypes = {
  'int',
  'double',
  'num',
  'bool',
  'dynamic',
  'float',
  'long',
  'char',
  'string',
  'number',
  'boolean',
  'any',
  'unknown',
  'never',
  'object',
  'u8',
  'u16',
  'u32',
  'u64',
  'u128',
  'usize',
  'i8',
  'i16',
  'i32',
  'i64',
  'i128',
  'isize',
  'f32',
  'f64',
  'str',
};

final _token = RegExp(
  r'(//[^\n]*|/\*[\s\S]*?\*/|<!--[\s\S]*?-->)' // 1 comment
  r'|(#[^\n]*)' // 2 hash comment (only some languages)
  r'''|("""[\s\S]*?"""|r?"(?:[^"\\\n]|\\.)*"|r?'(?:[^'\\\n]|\\.)*'|`(?:[^`\\]|\\.)*`)''' // 3 string
  r'|(\b(?:0x[0-9a-fA-F_]+|\d[\d_]*(?:\.\d+)?(?:e[+-]?\d+)?)\b)' // 4 number
  r'|([A-Za-z_$][\w$]*)', // 5 word
);

const _hashComments = {
  'python',
  'shell',
  'powershell',
  'yaml',
  'ruby',
  'toml',
  'r',
};

/// [code] as colored spans, one list per line (a block comment or string
/// that runs over lines keeps its color on each).
List<List<TextSpan>> highlightLines(
  String code,
  String language,
  CodeColors colors,
) {
  final lines = <List<TextSpan>>[[]];
  void emit(String text, Color color, {bool italic = false}) {
    final parts = text.split('\n');
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) lines.add([]);
      if (parts[i].isEmpty) continue;
      lines.last.add(
        TextSpan(
          text: parts[i],
          style: TextStyle(
            color: color,
            fontStyle: italic ? FontStyle.italic : null,
          ),
        ),
      );
    }
  }

  final hash = _hashComments.contains(language);
  var at = 0;
  for (final m in _token.allMatches(code)) {
    if (m.start > at) emit(code.substring(at, m.start), colors.plain);
    final text = m[0]!;
    if (m[1] != null && !hash ||
        m[1] != null && text.startsWith('<!--') ||
        m[2] != null && hash) {
      emit(text, colors.comment, italic: true);
    } else if (m[2] != null) {
      // `#` outside hash-comment languages: `#include`, CSS colors.
      emit(text, colors.plain);
    } else if (m[3] != null) {
      emit(text, colors.string);
    } else if (m[4] != null) {
      emit(text, colors.number);
    } else if (_keywords.contains(text)) {
      emit(text, colors.keyword);
    } else if (_builtinTypes.contains(text)) {
      emit(text, colors.type);
    } else if (code.startsWith('(', m.end)) {
      emit(text, colors.function);
    } else if (text[0].toUpperCase() == text[0] &&
        text[0].toLowerCase() != text[0]) {
      emit(text, colors.type);
    } else {
      emit(text, colors.plain);
    }
    at = m.end;
  }
  if (at < code.length) emit(code.substring(at), colors.plain);
  return lines;
}

const codeStyle = TextStyle(
  fontFamily: 'monospace',
  fontSize: 12.5,
  height: 1.55,
);

/// Code with line numbers, scrolled sideways rather than wrapped. A [marks]
/// entry per line ('+', '-' or ' ') tints added and removed lines.
class CodeBlock extends StatelessWidget {
  const CodeBlock(
    this.code, {
    super.key,
    this.language = '',
    this.marks,
    this.numbers = true,
    this.maxLines = 400,
  });

  final String code, language;
  final int maxLines;
  final List<String>? marks;
  final bool numbers;

  @override
  Widget build(BuildContext context) {
    final colors = CodeColors.of(context);
    var lines = highlightLines(code.replaceAll('\t', '    '), language, colors);
    final cut = lines.length > maxLines ? lines.length - maxLines : 0;
    if (cut > 0) lines = lines.sublist(0, maxLines);
    final width = '${lines.length + 1}'.length;
    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      // Tinted lines span the box, or the longest line when wider. The
      // screen stands in for the box: a LayoutBuilder would break inside the
      // tool steps' IntrinsicHeight.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MediaQuery.sizeOf(context).width - 72,
          ),
          child: IntrinsicWidth(
            child: _lines(context, lines, colors, width, cut),
          ),
        ),
      ),
    );
  }

  Widget _lines(
    BuildContext context,
    List<List<TextSpan>> lines,
    CodeColors colors,
    int width,
    int cut,
  ) {
    final marks = this.marks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < lines.length; i++)
          Container(
            color: switch (marks != null && i < marks.length ? marks[i] : ' ') {
              '+' => colors.added,
              '-' => colors.removed,
              _ => null,
            },
            padding: const EdgeInsets.only(left: 12, right: 14),
            child: Text.rich(
              TextSpan(
                children: [
                  if (numbers || marks != null)
                    TextSpan(
                      text:
                          '${numbers ? '${i + 1}'.padLeft(width) : ''}'
                          '${marks != null && i < marks.length ? ' ${marks[i]}' : ''}  ',
                      style: TextStyle(color: colors.gutter),
                    ),
                  ...lines[i],
                ],
              ),
              style: codeStyle.copyWith(color: colors.plain),
              softWrap: false,
            ),
          ),
        if (cut > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Text(
              context.uiText(
                '… $cut baris lagi',
                cut == 1 ? '… 1 more line' : '… $cut more lines',
              ),
              style: codeStyle.copyWith(color: colors.gutter),
            ),
          ),
      ],
    );
  }
}

/// Fenced code in an agent's reply: highlighted, with line numbers once it
/// is longer than a few lines.
class MarkdownCodeBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final code = element.children?.firstOrNull;
    final language = code is md.Element
        ? (code.attributes['class'] ?? '').replaceFirst('language-', '')
        : '';
    final text = element.textContent.replaceFirst(RegExp(r'\n$'), '');
    return SizedBox(
      width: double.infinity,
      child: CodeBlock(
        text,
        // A fence names `rust` or `rs`, `bash`…: both end up the same.
        language: languageOf('x.$language'),
        numbers: '\n'.allMatches(text).length >= 3,
      ),
    );
  }
}
