import 'helpers/test_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/work/tasks_view.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

class _NoCredentials implements CredentialRepository {
  @override
  Future<SavedPc?> read() async => null;
  @override
  Future<void> save(SavedPc value) async {}
  @override
  Future<void> clear() async {}
}

/// The shell's tabs and a task with its QA run lay out without overflow on
/// common phones and a tablet, at default and larger text.
void main() {
  const sizes = {
    '360x800': Size(360, 800),
    '375x812': Size(375, 812),
    '390x844': Size(390, 844),
    '412x915': Size(412, 915),
    '430x932': Size(430, 932),
    'tablet portrait': Size(800, 1280),
    'tablet landscape': Size(1280, 800),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('shell at $name, text ×$scale', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final terminal = TerminalCubit(_NoCredentials());
        final pipeline = PipelineCubit(DemoPipelineRepository(), terminal);
        addTearDown(() async {
          await pipeline.close();
          await terminal.close();
        });
        await tester.pumpWidget(
          testApp(
            terminal: terminal,
            pipeline: pipeline,
            locale: InterfaceLanguage.indonesian.locale,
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

        for (final label in ['Pekerjaan', 'GitHub', 'Lainnya', 'Chat']) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(label),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: label);
        }

        await tester.tap(find.text('Pekerjaan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tugas').first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        Future<void> openTask(String title) async {
          final task = find.text(title).hitTestable();
          await tester.scrollUntilVisible(
            task,
            120,
            scrollable: find.descendant(
              of: find.byType(TasksView),
              matching: find.byType(Scrollable),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(task);
          await tester.pumpAndSettle();
        }

        await openTask('Keyboard tidak menutupi kolom bayar');
        expect(tester.takeException(), isNull);
        // Its road and the steps of a station fit every width and text size.
        await tester.tap(find.text('Pipeline'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 2 dari 2'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('QA'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Dicoba di aplikasi'), findsOneWidget);
        expect(tester.takeException(), isNull);
        for (var i = 0; i < 2; i++) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        final details = find.text('Detail tugas');
        await tester.ensureVisible(details);
        await tester.pumpAndSettle();
        await tester.tap(details);
        await tester.pumpAndSettle();
        expect(find.text('BIL-16'), findsOneWidget);
        expect(find.textContaining('Prioritas'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
