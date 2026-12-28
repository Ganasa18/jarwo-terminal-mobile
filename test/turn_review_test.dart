import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Store extends Fake implements CredentialRepository {}

class _Pc extends TerminalCubit {
  _Pc() : super(_Store());
  bool conflict = false;
  final restores = <Json>[];
  String draft = '';
  final Json data = {
    'turn': 'abc',
    'at': 1000,
    'files': [
      for (int i = 0; i < 3; i++)
        {
          'path': 'lib/file$i.dart',
          'index': i,
          'can_restore': true,
          'add': 2,
          'del': 1,
        },
    ],
  };
  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    expect(params['id'], 'session');
    expect(params['turn'], 'abc');
    if (type == 'files') {
      return {
        'changes': [
          {'path': 'old.txt', 'status': 'M'},
        ],
      };
    }
    if (type == 'turn_restore') {
      restores.add(params);
      if (conflict) {
        return {
          'conflicts': [0],
        };
      }
      return {
        'review': {
          ...data,
          'files': [
            for (final f in objects(data['files']))
              if ((params['indices'] as List).contains(f['index']))
                {...f, 'restored': true, 'can_restore': false}
              else
                f,
          ],
        },
      };
    }
    return {
      'patch': '@@ -2 +2,2 @@\n-removed\n+added\n+second\n',
      'newer': '@@ -2 +2 @@\n-added\n+manual\n',
    };
  }
}

Future<_Pc> _open(WidgetTester t, {bool english = true}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final pc = _Pc();
  final feed = TurnReviews(pc, 'session', (s) => pc.draft = s);
  addTearDown(pc.close);
  addTearDown(feed.dispose);
  final items = transcriptItems({
    'items': [
      {'k': 'tool', 'name': 'jarwo_turn_review', 'text': '', 'review': pc.data},
    ],
  });
  final card = feed.card(items.single.review);
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: english
          ? const [InterfaceLanguage.delegate]
          : null,
      home: Scaffold(body: ListView(children: [card!])),
    ),
  );
  await t.pumpAndSettle();
  return pc;
}

Future<void> tap(WidgetTester t, String s) async {
  final target = find.text(s).last;
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Inline review and comment only prepare a draft', (t) async {
    final pc = await _open(t);
    await tap(t, 'file0.dart');
    await tap(t, 'Mark as reviewed');
    expect(find.textContaining('1 of 3 reviewed'), findsOneWidget);
    await tap(t, 'added');
    await t.enterText(find.byType(TextField), 'Check this');
    await t.pumpAndSettle();
    await tap(t, 'Add to chat draft');
    expect(pc.draft, 'lib/file0.dart:2\nCheck this');
    expect(pc.restores, isEmpty);
  });
  testWidgets('Workspace is separate and selected restore needs confirmation', (
    t,
  ) async {
    final pc = await _open(t);
    await tap(t, 'View all changes');
    await tap(t, 'Workspace');
    expect(find.text('old.txt'), findsOneWidget);
    expect(find.text('Restore options'), findsNothing);
    await tap(t, 'This turn');
    await tap(t, 'Restore options');
    await tap(t, 'Restore selected');
    await tap(t, 'file0.dart');
    await tap(t, 'file2.dart');
    await tap(t, 'Review selection');
    expect(pc.restores, isEmpty);
    await tap(t, 'Restore selected');
    expect(pc.restores.single['indices'], [0, 2]);
    expect(pc.restores.single['confirm'], true);
    expect(find.text('2 files restored'), findsOneWidget);
    await tap(t, 'Back to chat');
    expect(find.text('View all changes'), findsOneWidget);
  });
  testWidgets('Conflicts pause restore and can be excluded', (t) async {
    final pc = await _open(t);
    pc.conflict = true;
    for (final s in [
      'View all changes',
      'Restore options',
      'Restore all',
      'Restore all',
      'Compare edits',
    ]) {
      await tap(t, s);
    }
    expect(find.text('manual'), findsOneWidget);
    await tap(t, 'Change selection');
    expect(find.text('2 of 3 selected'), findsOneWidget);
    expect(pc.restores.length, 1);
  });
  testWidgets('Cancelling a single file in Indonesian leaves files untouched', (
    t,
  ) async {
    final pc = await _open(t, english: false);
    for (final s in [
      'Lihat semua perubahan',
      'Opsi pemulihan',
      'Pulihkan file',
      'file0.dart',
      'Batal',
    ]) {
      await tap(t, s);
    }
    expect(pc.restores, isEmpty);
  });
}
