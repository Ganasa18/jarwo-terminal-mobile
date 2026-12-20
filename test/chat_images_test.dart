import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/chat.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/views/widgets/chat_view.dart';

void main() {
  const pc = r'C:\Users\Tester\AppData\Local\JarwoTerminal\pasted\123.png';
  const temp = r'C:\Temp Folder\codex-clipboard-72ZO7V.png';
  const hp = r'C:\work\app\.jarwo\attachments\1-photo.jpg';
  const open = '<image name=[Image #1] path="$temp">';

  test('split Codex tags use the saved picture or the clipboard path', () {
    for (final saved in [true, false]) {
      final items = transcriptItems({
        'items': [
          {
            'k': 'user',
            'text': open,
            if (saved) 'pics': [pc],
          },
          {'k': 'user', 'text': '</image>'},
          {'k': 'user', 'text': 'cek preview'},
        ],
      });
      expect(items, hasLength(2));
      expect(items.first.images, [saved ? pc : temp]);
      expect(items.first.words, isEmpty);
      expect(items.last.words, 'cek preview');
    }
  });

  test('one saved picture does not replace a different clipboard image', () {
    final items = transcriptItems({
      'items': [
        {'k': 'user', 'text': open},
        {'k': 'user', 'text': '</image>'},
        {'k': 'user', 'text': '<image name=[Image #2] path="/tmp/b.png">'},
        {
          'k': 'user',
          'text': '',
          'pics': [pc],
        },
        {'k': 'user', 'text': '</image>'},
      ],
    });
    expect(items.single.images, [temp, pc]);
  });

  test('legacy saved pictures can be on the caption after the tags', () {
    final items = transcriptItems({
      'items': [
        {'k': 'user', 'text': open},
        {'k': 'user', 'text': '</image>'},
        {'k': 'user', 'text': '<image name=[Image #2] path="/tmp/b.png">'},
        {'k': 'user', 'text': '</image>'},
        {
          'k': 'user',
          'text': 'cek',
          'pics': [pc, '/saved/b.png'],
        },
      ],
    });
    expect(items.single.images, [pc, '/saved/b.png']);
    expect(items.single.words, 'cek');
  });

  test('multiple wrappers, phone lines and desktop pictures stay distinct', () {
    final items = transcriptItems({
      'items': [
        {
          'k': 'user',
          'text':
              '$open\r\n</image>\r\n<image name=[Image #2] path="/tmp/b.png"></image>\ncek',
        },
        {
          'k': 'user',
          'text': 'cek lagi\n\n${attachmentText(hp)}',
          'pics': [pc, hp, pc, null, 42, '', 'https://example.org/x.png'],
        },
        {'k': 'user', 'text': '</image>'},
        {'k': 'user', 'text': 'contoh $open'},
        {'k': 'agent', 'text': open},
      ],
    });
    expect(items.first.images, [temp, '/tmp/b.png']);
    expect(items.first.words, 'cek');
    expect(items[1].images, [pc, hp]);
    expect(items[1].words, 'cek lagi');
    expect(items[2].words, '</image>');
    expect(items[3].words, 'contoh $open');
    expect(items.last.images, isEmpty);
  });

  testWidgets('phone and PC image-only turns open in the same viewer', (
    tester,
  ) async {
    final fetched = <String>[];
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final images = ChatImages((path) async {
      fetched.add(path);
      return bytes;
    })..keep(hp, bytes);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            items: transcriptItems({
              'items': [
                {
                  'k': 'user',
                  'text': '',
                  'pics': [pc],
                },
                {'k': 'user', 'text': attachmentText(hp)},
              ],
            }),
            images: images,
            busy: false,
            status: '',
            elapsed: '',
            empty: '',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(fetched, [pc]);
    expect(find.byType(Image), findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byType(Image).at(i));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      Navigator.of(tester.element(find.byType(InteractiveViewer))).pop();
      await tester.pumpAndSettle();
    }
  });

  test(
    'explicit retry reloads a failed screenshot without repeating normal reads',
    () async {
      var calls = 0;
      final images = ChatImages((_) async {
        calls++;
        return calls == 1 ? null : Uint8List.fromList([1, 2]);
      });
      expect(await images.load('preview.png'), isNull);
      expect(await images.load('preview.png'), isNull);
      expect(calls, 1);
      expect(await images.retry('preview.png'), [1, 2]);
      expect(images.cached('preview.png'), [1, 2]);
      expect(calls, 2);
    },
  );

  test('a picture rendered again under its name is fetched anew', () async {
    var version = 1;
    var calls = 0;
    final images = ChatImages((_) async {
      calls++;
      return Uint8List.fromList([version]);
    });
    expect(await images.load('m1.png'), [1]);
    // Too soon after the first fetch: no new request.
    expect(await images.revalidate('m1.png'), isFalse);
    expect(calls, 1);
    version = 2;
    expect(await images.revalidate('m1.png', every: Duration.zero), isTrue);
    expect(images.cached('m1.png'), [2]);
    expect(await images.revalidate('m1.png', every: Duration.zero), isFalse);
    // Never loaded: nothing to check.
    expect(await images.revalidate('lain.png', every: Duration.zero), isFalse);
  });
}
