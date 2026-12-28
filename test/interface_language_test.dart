import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/app.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoCredentials implements CredentialRepository {
  @override
  Future<SavedPc?> read() async => null;

  @override
  Future<void> save(SavedPc value) async {}

  @override
  Future<void> clear() async {}
}

void main() {
  testWidgets('interface switches to English and restores the choice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final client = TerminalCubit(_NoCredentials());
    addTearDown(client.close);
    final languageItems = find.byType(CheckedPopupMenuItem<InterfaceLanguage>);

    await tester.pumpWidget(JarwoApp(client: client));
    await tester.pumpAndSettle();
    expect(find.text('Pasangkan PC Anda'), findsOneWidget);

    await tester.tap(find.byTooltip('Bahasa'));
    await tester.pumpAndSettle();
    expect(find.text('Bahasa Indonesia'), findsOneWidget);
    await tester.tap(languageItems.at(1));
    await tester.pumpAndSettle();
    expect(find.text('Pair your PC'), findsOneWidget);
    final context = tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(context), const Locale('en'));
    expect(MaterialLocalizations.of(context).copyButtonLabel, 'Copy');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(JarwoApp(client: client));
    await tester.pumpAndSettle();
    expect(find.text('Pair your PC'), findsOneWidget);

    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(languageItems.first);
    await tester.pumpAndSettle();
    expect(find.text('Pasangkan PC Anda'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
