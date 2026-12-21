import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/modules/pipeline/controllers/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/controllers/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/credentials.dart';
import 'package:jarwo_terminal_mobile/infrastructure/pipeline_demo.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/modules/pipeline/views/agent_settings_page.dart';
import 'package:jarwo_terminal_mobile/modules/pipeline/views/blueprint_page.dart';
import 'package:jarwo_terminal_mobile/modules/pipeline/views/flow_diagram_page.dart';
import 'package:jarwo_terminal_mobile/modules/pipeline/views/interview_page.dart';
import 'package:jarwo_terminal_mobile/modules/pipeline/views/new_blueprint_page.dart';
import 'package:jarwo_terminal_mobile/modules/pipeline/views/review_page.dart';
import 'package:jarwo_terminal_mobile/modules/pipeline/views/tasks_page.dart';
import 'package:jarwo_terminal_mobile/modules/home/views/shell_page.dart';
import 'package:jarwo_terminal_mobile/theme/terminal_theme.dart';

class _NoCredentials implements CredentialStore {
  @override
  Future<SavedPc?> read() async => null;
  @override
  Future<void> save(SavedPc value) async {}
  @override
  Future<void> clear() async {}
}

/// Every Pipeline screen renders on a phone with demo data, light and
/// dark, without layout errors; the main path is walked by taps.
void main() {
  late TerminalCubit terminal;
  late PipelineCubit pipeline;

  setUp(() {
    terminal = TerminalCubit(_NoCredentials());
    pipeline = PipelineCubit(DemoPipelineApi(), terminal);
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
          theme: terminalTheme(brightness),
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
        ShellPage(onToggleTheme: () {}),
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
    await show(tester, const TasksPage(name: 'billing-v2'));
    expect(find.text('Hentikan penjadwalan'), findsOneWidget);
    await tester.tap(find.text('Rekonsiliasi invoice ganda'));
    await tester.pumpAndSettle();
    expect(find.text('PINDAHKAN KE'), findsOneWidget);

    await show(tester, const AgentSettingsPage(name: 'billing-v2'));
    expect(find.text('Simpan pengaturan'), findsOneWidget);

    await pipeline.open('onboarding-flow');
    await show(
      tester,
      const ReviewPage(name: 'onboarding-flow', stage: 'alur'),
      settle: false,
    );
    expect(find.textContaining('Reviewer AI belum selesai'), findsOneWidget);

    await pipeline.open('billing-v3');
    await show(tester, const InterviewPage(name: 'billing-v3'));
    expect(find.text('Kirim jawaban'), findsOneWidget);
    expect(find.text('Disarankan agen'), findsOneWidget);

    await show(tester, const NewBlueprintPage());
    expect(find.text('Mulai interview'), findsOneWidget);
  });

  testWidgets('a flow diagram is drawn from the shapes on the PC', (
    tester,
  ) async {
    await pipeline.open('mobile-pipeline');
    await show(
      tester,
      const FlowDiagramPage(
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
    await show(tester, const BlueprintPage(name: 'onboarding-flow'));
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
