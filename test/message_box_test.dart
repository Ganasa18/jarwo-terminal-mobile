import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/photos/photos_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/photos/photos_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/add_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/composer.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// A phone with [count] photos; the newest has the highest id.
class _Phone implements PhotosRepository {
  _Phone(this.count, {this.allowed = PhotoAccess.all, this.answer});

  int count;
  PhotoAccess allowed;

  /// What the owner answers when asked.
  PhotoAccess? answer;
  final offsets = <int>[];
  int settings = 0;

  @override
  Future<PhotoAccess> access() async => allowed;

  @override
  Future<PhotoAccess> ask() async {
    final given = answer!;
    allowed = given == PhotoAccess.blocked ? PhotoAccess.none : given;
    return given;
  }

  @override
  Future<void> openSettings() async => settings++;

  @override
  Future<List<int>> page(int offset, int size) async {
    offsets.add(offset);
    return [
      for (var i = offset; i < count && i < offset + size; i++) count - i,
    ];
  }

  @override
  Future<Uint8List> thumbnail(int id, int size) async => _png;
}

Widget _app(Widget home, {String language = 'id', double text = 1}) =>
    MaterialApp(
      theme: appTheme(Brightness.dark),
      locale: Locale(language),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: const [
        InterfaceLanguage.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(text)),
        child: child!,
      ),
      home: home,
    );

class _Box extends StatefulWidget {
  const _Box({this.busy = false});

  final bool busy;

  @override
  State<_Box> createState() => _BoxState();
}

class _BoxState extends State<_Box> {
  final text = TextEditingController();
  late final focus = FocusNode()..addListener(() => setState(() {}));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const Spacer(),
        Composer(
          controller: text,
          focus: focus,
          images: const [],
          hint: 'Pesan ke Claude Code',
          enabled: true,
          sending: false,
          busy: widget.busy,
          usage: '45% konteks tersisa',
          model: 'Opus 5.5 (1M context)',
          onModel: () {},
          canKeys: true,
          onAdd: () {},
          onRemoveImage: (_) {},
          onSend: () {},
          onInterrupt: () {},
          onKey: (_) {},
          onChanged: () => setState(() {}),
        ),
      ],
    ),
  );
}

void main() {
  group('photos', () {
    test('older photos follow until the last, none twice', () async {
      final phone = _Phone(130);
      final cubit = PhotosCubit(phone, room: 4);
      await cubit.load();
      expect(cubit.state.photos.first, 130);
      expect(cubit.state.photos, hasLength(60));

      // Two scroll events at once read one page.
      final first = cubit.more();
      await cubit.more();
      await first;
      expect(phone.offsets, [0, 60]);

      // A photo taken meanwhile moves the others on by one.
      phone.count++;
      await cubit.more();
      expect(cubit.state.photos, hasLength(130));
      expect(cubit.state.photos.toSet(), hasLength(130));
      expect(cubit.state.photos.last, 1);
      expect(cubit.state.end, isTrue);
      await cubit.more();
      expect(phone.offsets, hasLength(3));
    });

    test('picks keep their order and stop at the room left', () async {
      final cubit = PhotosCubit(_Phone(10), room: 2);
      await cubit.load();
      cubit
        ..toggle(4)
        ..toggle(9)
        ..toggle(7);
      expect(cubit.state.picked, [4, 9]);
      cubit
        ..toggle(4)
        ..toggle(7);
      expect(cubit.state.picked, [9, 7]);
    });

    test('a lasting refusal leads to the settings, and back', () async {
      final phone = _Phone(
        3,
        allowed: PhotoAccess.none,
        answer: PhotoAccess.blocked,
      );
      final cubit = PhotosCubit(phone, room: 4);
      await cubit.load();
      expect(cubit.state.access, PhotoAccess.none);
      expect(phone.offsets, isEmpty);
      await cubit.allow();
      expect(cubit.state.access, PhotoAccess.blocked);

      await cubit.allow();
      expect(phone.settings, 1);
      await cubit.refresh();
      expect(cubit.state.access, PhotoAccess.blocked);
      phone.allowed = PhotoAccess.all;
      await cubit.refresh();
      expect(cubit.state.photos, [3, 2, 1]);
    });
  });

  group('message box', () {
    testWidgets('is one line until it is tapped, and keeps the keyboard', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const _Box()));
      expect(find.byTooltip('Kirim'), findsNothing);
      expect(find.text('Opus 5.5 (1M context)'), findsNothing);
      final box = tester.getRect(find.byType(Composer));
      expect(box.left, 0);
      expect(box.width, 800);
      expect(box.height, lessThan(72));

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(find.byTooltip('Kirim'), findsOneWidget);
      expect(find.text('Opus 5.5 (1M context)'), findsOneWidget);
      expect(find.text('45% konteks tersisa'), findsOneWidget);

      // The terminal keys wait behind their button.
      expect(find.text('Esc'), findsNothing);
      await tester.tap(find.byTooltip('Tampilkan tombol terminal'));
      await tester.pumpAndSettle();
      expect(find.text('Esc'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);

      // A message stays open without the keyboard.
      await tester.enterText(find.byType(TextField), 'halo');
      tester.state<_BoxState>(find.byType(_Box)).focus.unfocus();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Kirim'), findsOneWidget);
      expect(find.text('Esc'), findsNothing);
    });

    testWidgets('can stop the agent in both forms', (tester) async {
      await tester.pumpWidget(_app(const _Box(busy: true)));
      expect(find.byTooltip('Interupsi agen (Esc)'), findsOneWidget);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Interupsi agen (Esc)'), findsOneWidget);
      expect(find.byTooltip('Kirim'), findsNothing);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(const _Box(), text: 1.5));
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('+ sheet', () {
    Future<List<List<int>>> open(
      WidgetTester tester,
      _Phone phone, {
      String language = 'id',
      double text = 1,
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 740);
      addTearDown(tester.view.reset);
      final sent = <List<int>>[];
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAddSheet(
                context,
                photos: phone,
                room: 4,
                canAttach: true,
                canAttachFiles: true,
                note: '',
                onImage: (_) {},
                onPhotos: sent.add,
                onFile: () {},
              ),
              child: const Text('+'),
            ),
          ),
          language: language,
          text: text,
        ),
      );
      await tester.tap(find.text('+'));
      await tester.pumpAndSettle();
      return sent;
    }

    testWidgets('scrolls on through the photos and adds the picked ones', (
      tester,
    ) async {
      final phone = _Phone(200);
      final sent = await open(tester, phone);
      expect(find.text('Pilih foto'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Foto 2'));
      await tester.tap(find.bySemanticsLabel('Foto 1'));
      await tester.pumpAndSettle();
      expect(find.textContaining('2 dari 4', findRichText: true), findsOne);

      for (var i = 0; i < 12; i++) {
        await tester.fling(find.byType(ListView), const Offset(-300, 0), 6000);
        await tester.pumpAndSettle();
      }
      expect(phone.offsets, containsAllInOrder([0, 60, 120, 180]));

      await tester.tap(find.text('Tambahkan 2 foto'));
      await tester.pumpAndSettle();
      expect(sent, [
        [199, 200],
      ]);
      expect(find.text('Tempel gambar'), findsNothing);
    });

    testWidgets('asks for the photos only when tapped, in English too', (
      tester,
    ) async {
      final phone = _Phone(
        5,
        allowed: PhotoAccess.none,
        answer: PhotoAccess.some,
      );
      await open(tester, phone, language: 'en', text: 1.5);
      expect(phone.offsets, isEmpty);
      expect(find.text('Open gallery'), findsOneWidget);
      await tester.tap(find.text('Show photos here'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Photo 1'), findsOneWidget);
      expect(find.text('Choose photos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
