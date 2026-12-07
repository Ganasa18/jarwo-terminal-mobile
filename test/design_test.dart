import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/presentation/chat_view.dart';
import 'package:jarwo_terminal_mobile/presentation/design_card.dart';
import 'package:jarwo_terminal_mobile/domain/chat.dart';
import 'package:jarwo_terminal_mobile/domain/design.dart';

ChatItem _design(String id) => ChatItem(
  ChatKind.tool,
  '{}',
  name: 'mcp__jarwo-desain__tampilkan_desain',
  result:
      'Rancangan "Kartu" v1 (2 layar) sudah tampil di HP owner [design:$id].',
);

void main() {
  test('a design call names its set', () {
    expect(designIdOf(_design('17-kartu')), '17-kartu');
    expect(isDesignTool(_design('x')), isTrue);
    expect(isDesignTool(ChatItem(ChatKind.tool, '', name: 'Bash')), isFalse);
    expect(designIdOf(ChatItem(ChatKind.tool, '', name: 'Bash')), '');
    // Codex code mode: the call is inside a script run by its exec tool.
    final script = ChatItem(
      ChatKind.tool,
      'const r = await tools.mcp__jarwo_desain__tampilkan_desain({judul: "P"})',
      name: 'exec',
      result: 'Script completed\nRancangan "P" v1 [design:9-p]. Tunggu owner.',
    );
    expect(isDesignTool(script), isTrue);
    expect(designIdOf(script), '9-p');
    expect(
      isDesignTool(
        ChatItem(ChatKind.tool, 'grep tampilkan_desain', name: 'exec'),
      ),
      isFalse,
    );
  });

  test('a design is answered once the owner writes after it', () {
    final items = [
      ChatItem(ChatKind.user, 'rapikan kartu'),
      _design('a'),
      ChatItem(ChatKind.agent, 'cek dulu ya'),
      ChatItem(ChatKind.user, 'disetujui'),
      _design('b'),
    ];
    expect(answeredDesigns(items), {'a'});
  });

  test('a set from Buddy keeps only screens with pictures', () {
    final set = DesignSet.fromJson({
      'id': '1-kartu',
      'session': 's1',
      'title': 'Kartu',
      'kind': 'rancangan',
      'version': 0,
      'screens': [
        {
          'name': 'Izin',
          'images': [
            {'theme': 'gelap', 'path': 'C:/p/01-izin-gelap.png'},
            {'theme': 'terang', 'path': 'C:/p/01-izin-terang.png'},
          ],
        },
        {'name': 'Kosong', 'images': <Object>[]},
      ],
    });
    expect(set.version, 1);
    expect(set.isResult, isFalse);
    expect(set.label, 'Rancangan "Kartu" v1');
    expect(set.screens, hasLength(1));
    expect(set.screens.first.image('terang').path, 'C:/p/01-izin-terang.png');
    expect(set.screens.first.image('lain').path, 'C:/p/01-izin-gelap.png');
  });
  testWidgets('the card shows a mockup and puts approval in the composer', (
    tester,
  ) async {
    final filled = <String>[];
    final set = DesignSet.fromJson({
      'id': '1',
      'title': 'Kartu',
      'screens': [
        for (final n in ['Izin', 'Model', 'Terang'])
          {
            'name': n,
            'images': [
              {'path': 'C:/p/$n.png'},
            ],
          },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 340,
            child: DesignCard(
              set: set,
              answered: false,
              images: ChatImages((_) async => null),
              actions: DesignActions(fill: filled.add, send: (_) async {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('menunggu review'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget);
    await tester.tap(find.text('Setujui'));
    expect(filled, ['Rancangan "Kartu" v1 disetujui, lanjut implementasi.']);
  });
}
