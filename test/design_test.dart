import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_parts.dart';

import 'helpers/test_app.dart';

ChatItem _design(String id) => ChatItem(
  ChatKind.tool,
  '{}',
  name: 'mcp__jarwo-desain__tampilkan_desain',
  result:
      'Rancangan "Kartu" v1 (2 layar) sudah tampil di HP owner [design:$id].',
);

DesignSet _set(
  int v, {
  String session = 's',
  String kind = 'rancangan',
  String title = 'Panel',
  int? at,
  bool darkOnly = false,
}) => DesignSet.fromJson({
  'id': '$kind-$v',
  'title': title,
  'session': session,
  'kind': kind,
  'version': v,
  'at': at ?? v * 100,
  'screens': [
    if (v == 1)
      {
        'name': 'Home',
        'images': [
          {'path': 'home.png'},
        ],
      },
    {
      'name': 'Profil',
      'images': [
        {'theme': 'gelap', 'path': '$kind-$v-dark.png'},
        if (!darkOnly) {'theme': 'terang', 'path': '$kind-$v-light.png'},
      ],
    },
  ],
});

void main() {
  test(
    'comparison matches the closest earlier screen by session, title, name and theme',
    () {
      final latest = _set(4);
      final history = [_set(3, darkOnly: true), _set(2), latest, _set(1)];
      final screen = latest.screens.single;
      expect(
        latest.comparison(history, screen, 'gelap')?.$2.path,
        'rancangan-3-dark.png',
      );
      expect(
        latest.comparison(history, screen, 'terang')?.$2.path,
        'rancangan-2-light.png',
      );
      expect(
        latest.comparison([_set(1)], screen, 'terang')?.$2.path,
        'rancangan-1-light.png',
      );
      expect(
        latest.comparison(
          [
            _set(1, session: 'other'),
            _set(2, title: 'other'),
            _set(3, kind: 'hasil'),
            _set(5),
            latest,
          ],
          screen,
          'gelap',
        ),
        isNull,
      );
      final result = _set(1, kind: 'hasil', at: 250);
      expect(
        result.comparison(history, result.screens.last, 'gelap')?.$1.version,
        2,
      );
    },
  );

  testWidgets('compare loads on demand and returns to the marked revision', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final loads = <String>[];
    final replies = <String>[];
    final png = File('assets/brand/jarwo.png').readAsBytesSync();
    await tester.pumpWidget(
      testApp(
        home: Scaffold(
          body: DesignCard(
            set: _set(2),
            history: [_set(1)],
            answered: false,
            images: ChatImages((path) async {
              loads.add(path);
              return png;
            }),
            actions: DesignActions(
              fill: replies.add,
              send: (v) async => replies.add(v),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        MemoryImage(png),
        tester.element(find.byType(DesignCard)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();
    expect(loads, ['rancangan-2-light.png']);
    await tester.tap(find.byTooltip('Tandai area'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(110, 210), const Offset(90, 110));
    await tester.pump();
    expect(find.text('Revisi area ini'), findsOneWidget);
    await tester.tap(find.byTooltip('Bandingkan'));
    await tester.pumpAndSettle();
    expect(loads.last, 'rancangan-1-light.png');
    expect(find.text('Rancangan v1'), findsOneWidget);
    expect(find.text('Setujui'), findsNothing);
    final zoomTarget = find
        .descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Transform),
        )
        .first;
    final left = await tester.startGesture(const Offset(145, 330), pointer: 1);
    final right = await tester.startGesture(const Offset(215, 330), pointer: 2);
    await left.moveBy(const Offset(-35, 0));
    await right.moveBy(const Offset(35, 0));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    final zoom = tester
        .widget<Transform>(zoomTarget)
        .transform
        .getMaxScaleOnAxis();
    expect(zoom, greaterThan(1));
    await tester.tap(find.text('Sesudah'));
    await tester.pumpAndSettle();
    expect(find.text('Rancangan v2'), findsOneWidget);
    expect(
      tester.widget<Transform>(zoomTarget).transform.getMaxScaleOnAxis(),
      zoom,
    );
    expect(loads, hasLength(2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Revisi area ini'), findsOneWidget);
    await tester.tap(find.byTooltip('Lihat tema gelap'));
    await tester.pumpAndSettle();
    expect(find.text('Revisi area ini'), findsNothing);
    expect(replies, isEmpty);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(replies.single, contains('v2'));
  });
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
    // Source printed by grep or sed carries a placeholder, not a design.
    final source = ChatItem(
      ChatKind.tool,
      'grep -rn "tampilkan_desain\\|design:" src',
      name: 'exec',
      result: 'review.rs:95: sudah tampil di HP owner [design:{id}]. Jangan',
    );
    expect(isDesignTool(source), isFalse);
    expect(designIdOf(source), '');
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

  testWidgets('a PC screen shows whole, with its title in full', (
    tester,
  ) async {
    const title = 'Tes screenshot host dari PC yang judulnya panjang';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 340,
            child: DesignCard(
              set: DesignSet.fromJson({
                'id': '1-t',
                'title': title,
                'kind': 'hasil',
                'version': 1,
                'screens': [
                  {
                    'name': 'Layar PC',
                    'images': [
                      {'path': 'C:/p/pc.png', 'width': 1920, 'height': 1080},
                    ],
                  },
                ],
              }),
              answered: false,
              images: ChatImages((_) async => null),
              actions: DesignActions(fill: (_) {}, send: (_) async {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
    final box = tester.getSize(find.byType(ClipRRect).first);
    expect(box.width / box.height, closeTo(16 / 9, .01));
    expect(box.width, greaterThan(300));
  });
}
