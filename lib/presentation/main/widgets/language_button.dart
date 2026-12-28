import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/locale/locale_cubit.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<LocaleCubit>().state;
    return PopupMenuButton<InterfaceLanguage>(
      tooltip: selected.text('Bahasa', 'Language'),
      icon: const Icon(Icons.language),
      onSelected: context.read<LocaleCubit>().select,
      itemBuilder: (context) => [
        for (final language in InterfaceLanguage.values)
          CheckedPopupMenuItem(
            value: language,
            checked: selected == language,
            child: Text(language.label),
          ),
      ],
    );
  }
}
