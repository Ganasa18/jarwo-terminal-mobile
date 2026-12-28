import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/ui_manifest.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/agent_settings_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/flow_diagram_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/interview_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/new_blueprint_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/review_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/tasks_screen.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

class _NoCredentials implements CredentialRepository {
  @override
  Future<SavedPc?> read() async => null;
  @override
  Future<void> save(SavedPc value) async {}
  @override
  Future<void> clear() async {}
}

/// A PC that draws one more screen each time it is asked; [first] holds back
/// its first answer, and one answer gets lost on the way.
class _DrawingApi extends DemoPipelineRepository {
  final first = Completer<void>();
  int asked = 0;

  @override
  Future<UiManifest> uiManifest(String root, String name) async {
    await first.future;
    asked++;
    if (asked == 2) throw Exception('putus');
    final ready = asked == 1 ? 1 : 2;
    return UiManifest.fromJson({
      'design': 'Toko',
      'version': '1',
      'drawing': ready < 2,
      'screens': [
        for (var i = 0; i < 2; i++)
          {'name': 'L$i', 'path': i < ready ? 'p$i' : '', 'flows': <String>[]},
      ],
    });
  }
}

/// Every Pipeline screen renders on a phone with demo data, light and
/// dark, without layout errors; the main path is walked by taps.
void main() {
  late TerminalCubit terminal;
  late PipelineCubit pipeline;

  setUp(() {
    terminal = TerminalCubit(_NoCredentials());
    pipeline = PipelineCubit(DemoPipelineRepository(), terminal);
  });
  tearDown(() async {
    await pipeline.close();
    await terminal.close();
  });

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Brightness brightness = Brightness.light,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // A fresh tree per screen: nothing animates on from the last one.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: terminal),
          BlocProvider.value(value: pipeline),
        ],
        child: MaterialApp(
          locale: InterfaceLanguage.indonesian.locale,
          localizationsDelegates: const [
            InterfaceLanguage.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: [
            for (final l in InterfaceLanguage.values) l.locale,
          ],
          theme: appTheme(brightness),
          home: home,
        ),
      ),
    );
    // Some screens show a spinner while AI reviewers work: never settles.
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  for (final brightness in Brightness.values) {
    testWidgets('shell tabs and Pipeline (${brightness.name})', (tester) async {
      await show(
        tester,
        MainScreen(onToggleTheme: () {}),
        brightness: brightness,
      );
      Future<void> tab(String label) async {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          ),
        );
        await tester.pumpAndSettle();
      }

      expect(find.text('Pasangkan PC Anda'), findsOneWidget);
      await tab('Aktivitas');
      expect(find.text('PERLU PERHATIAN'), findsOneWidget);
      expect(find.textContaining('Interview billing-v3'), findsOneWidget);
      await tab('Tugas');
      expect(find.widgetWithText(ChoiceChip, 'Semua'), findsOneWidget);
      await tab('Lainnya');
      await tester.tap(find.text('Blueprint dan pipeline'));
      await tester.pumpAndSettle();
      expect(find.text('mobile-pipeline'), findsOneWidget);
      await tester.tap(find.text('mobile-pipeline'));
      await tester.pumpAndSettle();
      expect(find.text('Review UI'), findsWidgets);
      expect(find.text('Putuskan review ui'), findsOneWidget);
      await tester.tap(find.text('Putuskan review ui'));
      await tester.pumpAndSettle();
      expect(find.text('Suara seri'), findsOneWidget);
      await tester.tap(find.text('Minta revisi'));
      await tester.pumpAndSettle();
      expect(find.text('Simpan & kirim revisi'), findsOneWidget);
    });
  }

  testWidgets('review, interview, tasks, settings and new blueprint render', (
    tester,
  ) async {
    await pipeline.loadList();
    await pipeline.open('billing-v2');
    await show(tester, const TasksScreen(name: 'billing-v2'));
    expect(find.text('Hentikan penjadwalan'), findsOneWidget);
    await tester.tap(find.text('Rekonsiliasi invoice ganda'));
    await tester.pumpAndSettle();
    expect(find.text('PINDAHKAN KE'), findsOneWidget);

    await show(tester, const AgentSettingsScreen(name: 'billing-v2'));
    expect(find.text('Simpan pengaturan'), findsOneWidget);

    await pipeline.open('onboarding-flow');
    await show(
      tester,
      const ReviewScreen(name: 'onboarding-flow', stage: 'alur'),
      settle: false,
    );
    expect(find.textContaining('Reviewer AI belum selesai'), findsOneWidget);

    await pipeline.open('billing-v3');
    await show(tester, const InterviewScreen(name: 'billing-v3'));
    expect(find.text('Kirim jawaban'), findsOneWidget);
    expect(find.text('Disarankan agen'), findsOneWidget);

    await show(tester, const NewBlueprintScreen());
    expect(find.text('Mulai interview'), findsOneWidget);
  });

  testWidgets('the UI review shows screens as the PC draws them', (
    tester,
  ) async {
    final api = _DrawingApi();
    addTearDown(pipeline.close);
    pipeline = PipelineCubit(api, terminal);
    await pipeline.loadList();
    await pipeline.open('mobile-pipeline');
    await show(
      tester,
      const ReviewScreen(name: 'mobile-pipeline', stage: 'ui'),
      settle: false,
    );
    expect(find.text('PC sedang menyiapkan gambar layar'), findsOneWidget);
    api.first.complete();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('1 dari 2 layar siap'), findsOneWidget);
    // The next answer is lost: what is there stays, and it asks again.
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('1 dari 2 layar siap'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.textContaining('layar siap'), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    expect(api.asked, 3);
  });

  testWidgets('a flow diagram is drawn from the shapes on the PC', (
    tester,
  ) async {
    await pipeline.open('mobile-pipeline');
    await show(
      tester,
      const FlowDiagramScreen(
        blueprint: 'mobile-pipeline',
        diagram: 'spec mobile-pipeline - A1 Daftar akun',
      ),
      brightness: Brightness.dark,
    );
    expect(find.text('A1 Daftar akun'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(CustomPaint),
      ),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a blueprint is archived only after the owner confirms', (
    tester,
  ) async {
    await pipeline.open('onboarding-flow');
    await show(tester, const BlueprintScreen(name: 'onboarding-flow'));
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arsipkan blueprint'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(
      pipeline.state.blueprints.map((b) => b.name),
      contains('onboarding-flow'),
    );
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arsipkan blueprint'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arsipkan'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      pipeline.state.blueprints.map((b) => b.name),
      isNot(contains('onboarding-flow')),
    );
  });
}
