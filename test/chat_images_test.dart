import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_view.dart';

void main() {
  testWidgets(
    'unfinished edits appear in chat without a prompt and yield to a review',
    (tester) async {
      final items = [
        ChatItem(
          ChatKind.tool,
          '{"file_path":"a.dart","content":"cut',
          name: 'Write',
        ),
        ChatItem(
          ChatKind.tool,
          '*** Update File: a.dart\n*** Add File: b.dart',
          name: 'apply_patch',
        ),
        ChatItem(ChatKind.agent, 'Working'),
      ];
      expect(liveChanges(items).values.single, ['a.dart', 'b.dart']);
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatView(
              items: items,
              images: ChatImages((_) async => null),
              busy: true,
              status: '',
              elapsed: '',
              empty: '',
              onChanges: () => opened = true,
            ),
          ),
        ),
      );
      expect(find.text('2 file diubah'), findsOneWidget);
      await tester.tap(find.text('Tinjau'));
      expect(opened, isTrue);
      items.add(
        ChatItem(
          ChatKind.tool,
          '',
          review: {
            'turn': 't',
            'files': [
              {'path': 'a.dart'},
            ],
          },
        ),
      );
      expect(liveChanges(items), isEmpty);
      items.addAll([
        ChatItem(ChatKind.user, 'next'),
        ChatItem(ChatKind.tool, 'c.dart', name: 'edit_file'),
      ]);
      expect(liveChanges(items).values.single, ['c.dart']);
    },
  );

  testWidgets(
    'a missing image retries while visible and stops on a connection error',
    (tester) async {
      var calls = 0;
      final images = ChatImages((_) async {
        if (++calls == 1) throw const MissingChatImage();
        throw StateError('offline');
      });
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: ChatAttachment('late.png', images))),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(calls, 2);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pump(const Duration(seconds: 30));
      expect(calls, 2);
    },
  );

  testWidgets('a picture that is not made yet comes by itself', (tester) async {
    var now = DateTime(2026);
    Uint8List? made;
    final images = ChatImages((_) async {
      if (made == null) throw const MissingChatImage();
      return made;
    }, now: () => now);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatAttachment('out/late.png', images, width: 280, whole: true),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('late.png'), findsOneWidget);
    expect(find.text('Muncul sendiri begitu jadi'), findsOneWidget);
    // Nobody waits for ever: then it says so, and still looks now and then.
    now = now.add(const Duration(minutes: 3));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Tidak ada di PC'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    made = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
  });

  const pc = r'C:\Users\Tester\AppData\Local\JarwoTerminal\pasted\123.png';
  const temp = r'C:\Temp Folder\codex-clipboard-72ZO7V.png';
  const hp = r'C:\work\app\.jarwo\attachments\1-photo.jpg';
  const open = '<image name=[Image #1] path="$temp">';

  test('PC paths resolve once for both sides without fetching web URLs', () {
    final items = transcriptItems({
      'items': [
        {'k': 'user', 'text': 'cek "$temp"'},
        {'k': 'agent', 'text': '![hasil](docs/preview.png)'},
        {'k': 'agent', 'text': 'https://example.org/out/pic.jpg'},
        {
          'k': 'agent',
          'text': '',
          'pics': [pc],
        },
      ],
    });
    expect(chatPictures(items, r'D:\Orange Pi'), [
      temp,
      r'D:\Orange Pi\docs\preview.png',
      pc,
    ]);
    expect(mentionedImages('file:///D:/Orange%20Pi/shot.png', ''), [
      'D:/Orange Pi/shot.png',
    ]);
  });

  test(
    'cache evicts the least recently viewed bytes and reloads from PC',
    () async {
      final images = ChatImages((_) async => Uint8List(2), maxBytes: 4);
      images.keep('a', Uint8List(2));
      await images.load('b');
      expect(images.cached('a'), isNotNull);
      await images.load('c');
      expect(images.cached('b'), isNull);
      expect(await images.load('b'), isNotNull);
    },
  );

  testWidgets('user and agent paths render thumbnails across refreshes', (
    tester,
  ) async {
    final fetched = <String>[];
    final images = ChatImages((path) async {
      fetched.add(path);
      return base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
    });
    for (var i = 0; i < 2; i++) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatView(
              items: [
                ChatItem(ChatKind.user, temp),
                ChatItem(ChatKind.agent, '![hasil](docs/out.png)'),
              ],
              cwd: r'D:\app',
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
      expect(find.byType(Image), findsNWidgets(2));
    }
    expect(fetched, unorderedEquals([temp, r'D:\app\docs\out.png']));
  });

  test('flattened phone uploads keep the caption and gallery order', () {
    const other = r'D:\Orange Pi\.jarwo\attachments\2-next.png';
    final first = attachmentText(hp);
    final second = attachmentText(other);
    for (final gap in ['', ' ', '\n\n', '\r\n']) {
      final raw = 'bug di mobile$gap$first$gap$second';
      final item = ChatItem(ChatKind.user, raw);
      expect(item.words, 'bug di mobile');
      expect(item.images, [hp, other]);
      expect(chatPictures([item], ''), [hp, other]);
      expect(
        normalizePhoneAttachments(raw),
        'bug di mobile\n\n$first\n\n$second',
      );
    }
    for (final caption in [
      'contoh $first di pesan',
      'cek ${attachmentText(pc)}',
    ]) {
      final item = ChatItem(ChatKind.user, caption);
      expect(item.words, caption);
      expect(item.images, isEmpty);
    }
  });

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
                {'k': 'user', 'text': 'bug di mobile${attachmentText(hp)}'},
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
    expect(find.text('bug di mobile'), findsOneWidget);
    expect(find.textContaining(attachmentPrefix), findsNothing);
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
