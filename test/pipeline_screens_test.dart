import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/credentials.dart';
import 'package:jarwo_terminal_mobile/infrastructure/pipeline_demo.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/agent_settings_page.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/interview_page.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/new_blueprint_page.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/review_page.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/tasks_page.dart';
import 'package:jarwo_terminal_mobile/presentation/shell_page.dart';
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
    testWidgets('home and Pipeline tabs (${brightness.name})', (tester) async {
      await show(
        tester,
        ShellPage(onToggleTheme: () {}),
        brightness: brightness,
      );
      expect(find.text('PERLU KEPUTUSAN'), findsOneWidget);
      expect(find.textContaining('Interview billing-v3'), findsOneWidget);
      await tester.tap(find.text('Pipeline').last);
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
}
