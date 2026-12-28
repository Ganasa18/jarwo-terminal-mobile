import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/core/components/table/markdown_table.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/github_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_view.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_review.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

const _short = '''
| Tes | Hasil | Waktu |
|---|---|---|
| Login | **Lulus** | 2 |
| Bayar | Gagal | 15 |
''';

const _long = '''
| # | Celah | Cara menutup | Kapan |
|---|---|---|---|
| 1 | **Backup masih ada**, tersimpan dua kali: satu file dan satu folder | Hapus seluruh `D:/Contoh/toko-backup/` | Setelah login dengan versi baru berhasil |
| 2 | Isi memori bisa disalin | PIN lebih panjang | Kapan saja |
''';

Widget _chat(String text) => ChatView(
  items: [ChatItem(ChatKind.agent, text)],
  images: ChatImages((_) async => null),
  busy: false,
  status: '',
  elapsed: '',
  empty: '',
);

Future<void> _show(
  WidgetTester tester,
  Widget child, {
  double width = 390,
  double scale = 1,
  Brightness mode = Brightness.dark,
  InterfaceLanguage language = InterfaceLanguage.indonesian,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme(mode),
      locale: language.locale,
      supportedLocales: [for (final l in InterfaceLanguage.values) l.locale],
      localizationsDelegates: const [
        InterfaceLanguage.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: page!,
      ),
      home: Scaffold(body: child),
    ),
  );
  await tester.pump();
}

final _sideways = find.descendant(
  of: find.byType(MarkdownTable),
  matching: find.byType(SingleChildScrollView),
);

Finder _text(String text) => find.text(text, findRichText: true);

void main() {
  testWidgets('a short table fills the page and does not scroll', (
    tester,
  ) async {
    await _show(tester, _chat(_short), width: 600);
    expect(_sideways, findsNothing);
    expect(tester.getSize(find.byType(Table)).width, 560);
    // Numbers end together, at the right edge of the page.
    expect(tester.getTopRight(_text('2')).dx, closeTo(580, 3));
    expect(tester.getTopRight(_text('15')).dx, closeTo(580, 3));
  });

  testWidgets('long texts scroll sideways and the numbers of the rows stay', (
    tester,
  ) async {
    await _show(tester, _chat(_long));
    expect(_sideways, findsOneWidget);
    expect(_text('1'), findsOneWidget);
    final at = tester.getTopLeft(_text('1'));

    await tester.drag(_sideways, const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_text('1').first).dx, lessThan(0));
    expect(tester.getTopLeft(_text('1').last), at);

    await tester.drag(_sideways, const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(_text('1'), findsOneWidget);
  });

  testWidgets('no word is broken in two', (tester) async {
    for (final width in [320.0, 390.0, 600.0]) {
      await _show(tester, _chat(_long), width: width);
      for (final word in ['tersimpan', 'berhasil', 'panjang', 'menutup']) {
        final paragraph = tester
            .renderObjectList<RenderParagraph>(
              find.descendant(
                of: find.byType(Table),
                matching: find.byType(RichText),
              ),
            )
            .firstWhere((p) => p.text.toPlainText().contains(word));
        final start = paragraph.text.toPlainText().indexOf(word);
        expect(
          paragraph.getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + word.length),
          ),
          hasLength(1),
          reason: '$word at $width',
        );
      }
    }
  });

  testWidgets('a reply still being written grows its table', (tester) async {
    await _show(tester, _chat('| A | B |\n|---|---|\n| x | 1 |'));
    expect(tester.getTopRight(_text('1')).dx, closeTo(370, 3));
    await _show(
      tester,
      _chat('| A | B | C |\n|---|---|---|\n| x | 1 | 2 |\n| y | dua | 3 |'),
    );
    expect(tester.takeException(), isNull);
    expect(_text('dua'), findsOneWidget);
    // No longer a column of numbers.
    expect(
      tester.getTopLeft(_text('1')).dx,
      tester.getTopLeft(_text('dua')).dx,
    );
  });

  testWidgets('a cell is a line of text, whatever it starts with', (
    tester,
  ) async {
    await _show(
      tester,
      _chat(r'''
| Nama | Isi |
|---|---|
| kosong | - |
| nomor | 1. Pertama |
| judul | # lima |
| garis | --- |
| pipa | a \| b |
| folder | `D:\toko\baru` |
| baris | satu<br>dua |
| minus | -5 derajat |
| tebal | ***penting*** |
| pendek |
'''),
      width: 800,
    );
    for (final text in [
      '-',
      '1. Pertama',
      '# lima',
      '---',
      'a | b',
      r'D:\toko\baru',
      'satu\ndua',
      '-5 derajat',
      'penting',
    ]) {
      expect(_text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('a table with lines that do not match loses nothing around it', (
    tester,
  ) async {
    for (final text in [
      '| A | B | C |\n|---|---|\n| 1 | 2 | 3 |',
      'A\n|---|---|\nsesudah',
      '> | A | B |\n|---|---|\n| 1 | 2 |',
      '- | A | B |\n|---|\n',
    ]) {
      await _show(tester, _chat('$text\n\nAkhir'));
      expect(tester.takeException(), isNull, reason: text);
      expect(_text('Akhir'), findsOneWidget, reason: text);
    }
  });

  testWidgets('pictures in a table on GitHub are named', (tester) async {
    await _show(
      tester,
      const SingleChildScrollView(
        child: GithubText(
          '| Before | After |\n|---|---|\n| ![](https://x/a.png) | ![new](https://x/b.png) |',
        ),
      ),
      language: InterfaceLanguage.english,
    );
    expect(_text('[picture]'), findsOneWidget);
    expect(_text('[picture: new]'), findsOneWidget);
  });

  testWidgets('every page with tables holds at 320 px with large text', (
    tester,
  ) async {
    final quoted = _short.trim().split('\n').map((l) => '> $l').join('\n');
    final text = '$_short\n\n$quoted\n\n$_long';
    for (final mode in Brightness.values) {
      for (final page in [
        _chat(text),
        SingleChildScrollView(child: GithubText(text)),
        SessionSummary(tasks: const [], markdown: text),
      ]) {
        await _show(tester, page, width: 320, scale: 2, mode: mode);
        expect(tester.takeException(), isNull);
        expect(
          find.byType(MarkdownTable, skipOffstage: false),
          findsNWidgets(3),
        );
      }
    }
  });
}
