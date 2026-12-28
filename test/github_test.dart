import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

import 'helpers/test_app.dart';
import 'helpers/work_pc.dart';

/// The GitHub tab on a PC that answers from a script: reading, and exactly
/// what is sent when the owner comments, reviews and merges.
void main() {
  late WorkPc pc;
  late PipelineCubit pipeline;

  Future<void> show(
    WidgetTester tester, {
    WorkPc? on,
    Locale locale = const Locale('id'),
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    pc = on ?? WorkPc();
    pipeline = PipelineCubit(DemoPipelineRepository(), pc);
    addTearDown(() async {
      await pipeline.close();
      await pc.close();
    });
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        terminal: pc,
        pipeline: pipeline,
        locale: locale,
        theme: appTheme(Brightness.dark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('GitHub'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> openPull(WidgetTester tester) =>
      tap(tester, find.textContaining('Pendaftaran merchant'));

  testWidgets('pull requests: what needs the owner comes first', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('Butuh kamu'), findsOneWidget);
    expect(find.textContaining('Menunggu review kamu'), findsOneWidget);
    expect(find.textContaining('Siap digabung'), findsOneWidget);
    expect(find.textContaining('Tes gagal'), findsOneWidget);
    // Two of them, on the tab.
    expect(find.widgetWithText(Badge, '2'), findsWidgets);
    expect(find.text('Halaman masuk'), findsNothing);
    await tap(tester, find.text('Sudah digabung'));
    expect(find.text('Halaman masuk'), findsOneWidget);
    expect(pc.of('github_list').map((r) => r['root']).toSet(), {'/toko'});
  });

  testWidgets('issues: read, comment, and make a new one', (tester) async {
    await show(tester);
    await tap(tester, find.text('Issue  2'));
    expect(find.text('Untuk kamu'), findsOneWidget);
    await tap(tester, find.text('Nomor telepon ganda masih diterima'));
    expect(find.text('Issue #131'), findsOneWidget);
    expect(find.text('Terbuka · bug'), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' Saya cek. ');
    await tester.pump();
    await tap(tester, find.text('Kirim'));
    expect(pc.of('github_comment').single, {
      'root': '/toko',
      'number': 131,
      'text': 'Saya cek.',
    });
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Buat issue'));
    await tester.enterText(find.byType(TextField).first, 'Struk terpotong');
    await tester.pump();
    await tap(tester, find.widgetWithText(FilledButton, 'Buat issue'));
    expect(pc.of('github_issue_new').single['title'], 'Struk terpotong');
    expect(find.text('Issue #132'), findsOneWidget);
  });

  testWidgets('a comment on a line goes with the approval, once', (
    tester,
  ) async {
    await show(tester);
    await openPull(tester);
    expect(find.text('5 tes lulus'), findsOneWidget);
    expect(find.textContaining('bot'), findsNothing);
    expect(find.textContaining('menyetujui'), findsOneWidget);
    await tap(tester, find.text('File  2'));
    await tap(tester, find.text('merchant.ts'));
    expect(find.text('Bagaimana kalau ditulis dengan +62?'), findsOneWidget);
    await tap(tester, find.textContaining('const tel = normal'));
    expect(find.text('Komentar di baris 46'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Nama yang jelas?');
    await tester.pump();
    await tap(tester, find.text('Simpan ke review'));
    expect(find.text('Belum dikirim, ikut review kamu'), findsOneWidget);
    expect(pc.of('github_review'), isEmpty);
    await tap(tester, find.text('Review (1)'));
    expect(find.text('1 komentarmu di file ikut terkirim.'), findsOneWidget);
    // Nothing is written twice when GitHub refuses.
    pc.broken['github_review'] = StateError('GitHub menolak permintaan ini');
    await tap(tester, find.text('Kirim persetujuan'));
    expect(find.text('GitHub menolak permintaan ini'), findsOneWidget);
    pc.broken.clear();
    await tap(tester, find.text('Kirim persetujuan'));
    expect(pc.of('github_review'), hasLength(2));
    expect(pc.of('github_review').last, {
      'root': '/toko',
      'number': 128,
      'sha': sha,
      'verdict': 'approve',
      'text': '',
      'comments': [
        {
          'path': 'src/daftar/merchant.ts',
          'line': 46,
          'side': 'new',
          'text': 'Nama yang jelas?',
        },
      ],
    });
    expect(find.text('Belum dikirim, ikut review kamu'), findsNothing);
    // The second file is too large for the phone and says so.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('File berikutnya'));
    expect(find.textContaining('terlalu besar'), findsOneWidget);
  });

  testWidgets('a removed line is commented on by its old number', (
    tester,
  ) async {
    await show(tester);
    await openPull(tester);
    await tap(tester, find.text('File  2'));
    await tap(tester, find.text('merchant.ts'));
    await tap(tester, find.textContaining('used(name)'));
    await tester.enterText(find.byType(TextField), 'Kenapa dihapus?');
    await tester.pump();
    await tap(tester, find.text('Simpan ke review'));
    await tap(tester, find.text('Review (1)'));
    // Asking for changes needs a reason.
    await tap(tester, find.text('Minta perubahan'));
    final send = find.widgetWithText(
      FilledButton,
      'Kirim permintaan perubahan',
    );
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Lihat komentar');
    await tester.pump();
    await tap(tester, send);
    final review = pc.of('github_review').single;
    expect(review['verdict'], 'changes');
    expect(review['comments'], [
      {
        'path': 'src/daftar/merchant.ts',
        'line': 43,
        'side': 'old',
        'text': 'Kenapa dihapus?',
      },
    ]);
  });

  testWidgets('a line comment is answered and solved', (tester) async {
    await show(tester);
    await openPull(tester);
    await tap(tester, find.text('Balas'));
    await tester.enterText(find.byType(TextField).last, 'Oke, terima kasih.');
    await tester.pump();
    await tap(tester, find.text('Kirim').last);
    expect(pc.of('github_reply').single, {
      'root': '/toko',
      'number': 128,
      'comment': 100,
      'text': 'Oke, terima kasih.',
    });
    await tap(tester, find.text('Tandai selesai'));
    expect(pc.of('github_solve').single['solved'], true);
  });

  testWidgets('commits show their files, without comments on lines', (
    tester,
  ) async {
    await show(tester);
    await openPull(tester);
    await tap(tester, find.text('Commit  2'));
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Kemarin'), findsOneWidget);
    await tap(tester, find.text('Tolak nomor telepon yang sudah dipakai'));
    expect(find.text('Commit a3f9c21'), findsOneWidget);
    expect(pc.of('github_files').single['sha'], sha);
    await tap(tester, find.text('merchant.ts'));
    expect(find.textContaining('Ketuk sebuah baris'), findsNothing);
    expect(find.text('Review'), findsNothing);
  });

  testWidgets('the owner merges their own, exactly the commit they read', (
    tester,
  ) async {
    final own = WorkPc()..pull = pullJson(mine: true);
    await show(tester, on: own);
    await openPull(tester);
    expect(find.text('Review'), findsNothing);
    await tap(tester, find.text('Gabungkan'));
    expect(find.text('Gabungkan ke main?'), findsOneWidget);
    expect(find.textContaining('PR buatanmu sendiri'), findsOneWidget);
    expect(pc.of('github_merge'), isEmpty);
    await tap(tester, find.widgetWithText(FilledButton, 'Gabungkan').last);
    expect(pc.of('github_merge').single, {
      'root': '/toko',
      'number': 128,
      'sha': sha,
      'method': 'merge',
    });
    // Their own can only be commented on.
    await tap(tester, find.byTooltip('Pilihan lain'));
    await tap(tester, find.text('Kirim review'));
    expect(find.text('Setujui'), findsNothing);
    expect(find.text('Komentar saja'), findsOneWidget);
  });

  testWidgets('what cannot be merged says why', (tester) async {
    final own = WorkPc()
      ..pull = pullJson(
        mine: true,
        more: {
          'conflicts': true,
          'checks': {
            'pass': 1,
            'wait': 0,
            'failed': ['lint'],
          },
        },
      );
    await show(tester, on: own);
    await openPull(tester);
    expect(find.text('Tes gagal: lint'), findsOneWidget);
    await tap(tester, find.text('Gabungkan'));
    expect(find.textContaining('Bentrok dengan main'), findsOneWidget);
    final merge = find.widgetWithText(FilledButton, 'Gabungkan').last;
    expect(tester.widget<FilledButton>(merge).onPressed, isNull);
  });

  testWidgets('an older PC, and a project that is not on GitHub', (
    tester,
  ) async {
    await show(tester, on: WorkPc(capabilities: const {}));
    expect(find.textContaining('Perbarui Jarwo Terminal'), findsOneWidget);
    expect(pc.calls.where((c) => c.$1.startsWith('github')), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await show(
      tester,
      on: WorkPc()
        ..broken['github_list'] = StateError('Proyek ini tidak ada di GitHub'),
      locale: const Locale('en'),
    );
    expect(find.text('This project is not on GitHub'), findsOneWidget);
  });

  testWidgets('search asks for both open and closed ones', (tester) async {
    await show(tester);
    await tap(tester, find.byTooltip('Cari'));
    await tester.enterText(find.byType(TextField), 'total');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.textContaining('Perbaiki total'), findsOneWidget);
    expect(find.textContaining('Menu kasir'), findsNothing);
    expect(pc.of('github_list').last['query'], 'total');
    await tap(tester, find.byTooltip('Tutup pencarian'));
    expect(find.textContaining('Menu kasir'), findsOneWidget);
  });

  for (final locale in const [Locale('id'), Locale('en')]) {
    testWidgets('every page fits a small phone with large text ($locale)', (
      tester,
    ) async {
      await show(
        tester,
        locale: locale,
        size: const Size(320, 640),
        scale: 1.4,
      );
      final id = locale.languageCode == 'id';
      await openPull(tester);
      await tap(tester, find.text(id ? 'Commit  2' : 'Commits  2'));
      await tap(tester, find.text(id ? 'File  2' : 'Files  2'));
      await tap(tester, find.text('merchant.ts'));
      await tap(tester, find.text('Review'));
      expect(tester.takeException(), isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(tester, find.byType(PopupMenuButton<VoidCallback>));
      await tap(tester, find.text(id ? 'Gabungkan' : 'Merge'));
      expect(tester.takeException(), isNull);
    });
  }

  test('ready to merge only when GitHub knows of nothing in the way', () {
    GithubRow of(Map<String, dynamic> more) =>
        GithubRow.fromJson(row(1, 't', {'mine': true, ...more}));
    expect(of({}).needsYou, isTrue);
    for (final no in [
      {'conflicts': null},
      {'conflicts': true},
      {'checks': 'wait'},
      {'checks': 'fail'},
      {'review': 'needed'},
      {'draft': true},
      {'state': 'merged'},
    ]) {
      expect(of(no).ready, isFalse, reason: '$no');
    }
    expect(of({'review': 'changes'}).needsYou, isTrue);
    expect(of({'mine': false}).needsYou, isFalse);
    expect(of({'mine': false, 'asked': true}).needsYou, isTrue);
  });

  test(
    'another project starts with its own lists and keeps the drafts',
    () async {
      final pc = WorkPc();
      final pipeline = PipelineCubit(DemoPipelineRepository(), pc);
      final github = GithubCubit(pc, pipeline);
      await pumpEventQueue();
      expect(github.state.needsYou, 2);
      const draft = LineDraft(path: 'a', line: 1, old: false, text: 'x');
      github.keepDrafts('/toko', 128, const [draft]);
      pipeline.selectRoot('/lain');
      await Future<void>.delayed(Duration.zero);
      expect(github.state.root, '/lain');
      expect(github.drafts('/lain', 128), isEmpty);
      expect(github.drafts('/toko', 128), [draft]);
      await pumpEventQueue();
      expect(pc.of('github_list').last['root'], '/lain');
      unawaited(github.close());
      await pipeline.close();
      await pc.close();
    },
  );
}
