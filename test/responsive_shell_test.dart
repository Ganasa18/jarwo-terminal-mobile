import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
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
              theme: appTheme(Brightness.dark),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: MainScreen(onToggleTheme: () {}),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final label in ['Tugas', 'Aktivitas', 'Lainnya', 'Chat']) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(label),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: label);
        }

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Tugas'),
          ),
        );
        await tester.pumpAndSettle();
        final qa = find.widgetWithText(ChoiceChip, 'QA 1');
        await tester.ensureVisible(qa);
        await tester.pumpAndSettle();
        await tester.tap(qa);
        await tester.pumpAndSettle();
        expect(tester.widget<ChoiceChip>(qa).selected, isTrue);
        expect(find.text('BIL-11'), findsNothing);
        await tester.tap(find.text('BIL-16'));
        await tester.pumpAndSettle();
        expect(find.text('Sedang diuji di VM'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
