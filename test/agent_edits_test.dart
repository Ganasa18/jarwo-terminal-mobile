import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_edit.dart';
import 'package:jarwo_terminal_mobile/presentation/session/changes_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/edits_pc.dart';
import 'helpers/test_app.dart';

Future<void> _open(
  WidgetTester t,
  EditsPc pc, {
  Size size = const Size(390, 1600),
  double scale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(pc.close);
  await t.pumpWidget(
    testApp(
      terminal: pc,
      locale: const Locale('en'),
      home: const ChangesScreen(sessionId: 's'),
    ),
  );
  await t.pump(const Duration(milliseconds: 100));
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pump(const Duration(milliseconds: 100));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('an empty agent list opens Git changes automatically', (t) async {
    final pc = EditsPc()..files.clear();
    await _open(t, pc);
    expect(find.textContaining('pubspec.lock'), findsOneWidget);
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('A part is put back, undone, and a file accepted', (t) async {
    final pc = EditsPc();
    await _open(t, pc);
    expect(find.text('3 files wait for your decision'), findsOneWidget);
    expect(find.text('Line 12 · class CartTotal'), findsOneWidget);
    expect(find.textContaining('freeShippingFrom = 250000'), findsOneWidget);

    await _tap(t, find.byTooltip('Revert this part').last);
    expect(pc.decisions.single['part'], 1);
    expect(pc.decisions.single['action'], 'revert');
    expect(find.textContaining('coupon.expired'), findsNothing);
    await _tap(t, find.text('Undo'));
    expect(find.textContaining('coupon.expired'), findsOneWidget);

    await _tap(t, find.text('Accept').first);
    expect(find.text('1 of 3 files decided'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.textContaining('coupon.expired'), findsNothing);
    await _tap(t, find.text('Accept the rest'));
    expect(pc.decisions.last.containsKey('path'), false);
    expect(find.text('Everything is decided'), findsOneWidget);
    expect(find.text('Accept the rest'), findsNothing);
  });

  testWidgets('Everything is put back only after asking', (t) async {
    final pc = EditsPc()..files.last['changed'] = true;
    await _open(t, pc);
    await _tap(t, find.text('Revert all'));
    expect(find.text('Revert 3 files?'), findsOneWidget);
    await _tap(t, find.text('Cancel'));
    expect(pc.decisions, isEmpty);
    await _tap(t, find.text('Revert all'));
    await _tap(t, find.widgetWithText(FilledButton, 'Revert'));
    expect(find.text('Reverted'), findsNWidgets(2));
    expect(find.textContaining('1 file was not reverted'), findsOneWidget);
  });

  testWidgets('Newer edits are shown before they are lost', (t) async {
    final pc = EditsPc()..files.first['changed'] = true;
    await _open(t, pc);
    expect(find.byTooltip('Revert this part'), findsNothing);
    await _tap(t, find.text('Show'));
    expect(find.textContaining('mine'), findsOneWidget);
    await _tap(t, find.text('Revert').first);
    expect(pc.decisions, isEmpty);
    expect(find.text('Revert cart_total.dart?'), findsOneWidget);
    await _tap(t, find.widgetWithText(FilledButton, 'Revert'));
    expect(pc.decisions.single['force'], true);
    expect(find.text('Reverted'), findsOneWidget);
  });

  testWidgets('While the agent works, and for a card, nothing is put back', (
    t,
  ) async {
    final pc = EditsPc(status: 'busy');
    await _open(t, pc);
    expect(find.textContaining('still working'), findsOneWidget);
    await _tap(t, find.text('Revert').first);
    expect(pc.decisions, isEmpty);
    await _tap(t, find.text('Accept').first);
    expect(pc.decisions.single['action'], 'keep');
  });

  testWidgets('A card’s files are only read, other changes are a tap away', (
    t,
  ) async {
    final pc = EditsPc()
      ..locked = true
      ..others = 2;
    await _open(t, pc);
    expect(find.text('3 files changed by the agent'), findsOneWidget);
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Accept all'), findsNothing);
    await _tap(t, find.textContaining('2 more files changed'));
    expect(find.text('2 changed files'), findsOneWidget);
    await _tap(t, find.text('cart_total.dart'));
    expect(find.text('Line 12 · class CartTotal'), findsOneWidget);
  });

  testWidgets('An older PC still shows the folder’s changes', (t) async {
    final pc = EditsPc(edits: false);
    await _open(t, pc);
    expect(pc.asked, ['files']);
    expect(find.text('This agent'), findsNothing);
    expect(find.text('2 changed files'), findsOneWidget);
  });

  testWidgets('Nothing overflows on a small phone with large text', (t) async {
    final pc = EditsPc()
      ..others = 1
      ..files[1]['did'] = 'reverted'
      ..files.last['changed'] = true;
    await _open(t, pc, size: const Size(320, 640), scale: 1.6);
    expect(t.takeException(), isNull);
    await t.drag(find.byType(ListView).first, const Offset(0, -1200));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  test('A PC that is busy with another request is asked again', () async {
    final pc = EditsPc()..refusals = 2;
    final edits = AgentEditsCubit(pc, 's');
    await edits.load(code: true);
    expect(edits.state.files, hasLength(3));
    expect(edits.state.diffs.values.every((d) => d.hunks.isNotEmpty), true);
    pc.files.first['patch'] = shippingPatch;
    await edits.load(code: true);
    expect(edits.state.diffs[edits.state.files.first.key]!.hunks, hasLength(1));
    final outcome = await edits.decide(
      EditAction.keep,
      file: edits.state.files.first,
    );
    expect(outcome.problem, '');
    expect(edits.state.waiting, hasLength(2));
    await edits.close();
    await pc.close();
  });

  testWidgets('The chat says in one line what a turn changed', (t) async {
    final pc = EditsPc();
    var opened = 0;
    final feed = TurnReviews(pc, 's', (_) {}, openChanges: () => opened++);
    addTearDown(pc.close);
    addTearDown(feed.dispose);
    final line = feed.card({
      'turn': 'b',
      'files': [
        {'path': 'a.dart', 'index': 0, 'add': 6, 'del': 2},
        {'path': 'b.dart', 'index': 1, 'add': 8, 'del': 0},
      ],
      'others': 1,
    });
    await t.pumpWidget(
      testApp(
        locale: const Locale('en'),
        home: Scaffold(body: ListView(children: [line!])),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('3 files changed'), findsOneWidget);
    expect(find.text('+14  −2'), findsOneWidget);
    await _tap(t, find.text('Review'));
    expect(opened, 1);
    for (final file in pc.files) {
      file['did'] = 'kept';
    }
    feed.refresh();
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('3 files accepted'), findsOneWidget);
    expect(find.text('Review'), findsNothing);
  });
}
