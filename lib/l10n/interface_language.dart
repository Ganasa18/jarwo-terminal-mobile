import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

enum InterfaceLanguage {
  indonesian('id', 'Bahasa Indonesia'),
  english('en', 'English');

  const InterfaceLanguage(this.code, this.label);

  final String code, label;

  Locale get locale => Locale(code);

  static InterfaceLanguage fromCode(String? code) =>
      code == english.code ? english : indonesian;

  String text(String indonesian, String english) =>
      this == InterfaceLanguage.english ? english : indonesian;

  static const delegate = _InterfaceLanguageDelegate();
}

class _InterfaceLanguageDelegate
    extends LocalizationsDelegate<InterfaceLanguage> {
  const _InterfaceLanguageDelegate();

  @override
  bool isSupported(Locale locale) => InterfaceLanguage.values.any(
    (language) => language.code == locale.languageCode,
  );

  @override
  Future<InterfaceLanguage> load(Locale locale) =>
      SynchronousFuture(InterfaceLanguage.fromCode(locale.languageCode));

  @override
  bool shouldReload(_InterfaceLanguageDelegate old) => false;
}

extension InterfaceText on BuildContext {
  InterfaceLanguage get interfaceLanguage =>
      Localizations.of<InterfaceLanguage>(this, InterfaceLanguage) ??
      InterfaceLanguage.indonesian;

  bool get english => interfaceLanguage == InterfaceLanguage.english;

  String uiText(String indonesian, String english) =>
      interfaceLanguage.text(indonesian, english);
}
