import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/bloc/theme/theme_cubit.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/language_button.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/more/widgets/pc_details_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/handoff_sheet.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// Tools that stay out of daily chat: Pipeline, usage, handoff, the paired
/// PC and preferences.
@RoutePage()
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellCubit>().state;
    final state = context.watch<TerminalCubit>().state;
    final active = state.session(shell.active);
    final unpaired = state.phase == ConnectionPhase.unpaired;
    final dark = Theme.of(context).brightness == Brightness.dark;
    void push(PageRouteInfo route) =>
        unawaited(context.router.push<void>(route));

    return Scaffold(
      appBar: shellAppBar(context, title: context.uiText('Lainnya', 'More')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _Header(context.uiText('Workspace', 'Workspace')),
          _Item(
            icon: Icons.account_tree_outlined,
            title: context.uiText(
              'Blueprint dan pipeline',
              'Blueprints and pipeline',
            ),
            onTap: () => push(const BlueprintListRoute()),
          ),
          if (state.capabilities.contains('files'))
            _Item(
              icon: Icons.difference_outlined,
              title: context.uiText('File berubah', 'Changed files'),
              value: active == null
                  ? context.uiText('Buka sesi dulu', 'Open a session first')
                  : active.projectName,
              onTap: active == null
                  ? null
                  : () => push(ChangesRoute(sessionId: active.id)),
            ),
          _Header(context.uiText('Agen', 'Agents')),
          _Item(
            icon: Icons.bar_chart,
            title: context.uiText('Pemakaian dan batas', 'Usage and limits'),
            onTap: unpaired ? null : () => push(const TokenUsageRoute()),
          ),
          _Item(
            icon: Icons.swap_horiz,
            title: context.uiText('Pindah agen', 'Session handoff'),
            value: active == null
                ? context.uiText('Buka sesi dulu', 'Open a session first')
                : active.projectName,
            onTap: active == null || !state.connected
                ? null
                : () => unawaited(showHandoff(context, active)),
          ),
          _Header(context.uiText('Perangkat', 'Device')),
          _Item(
            icon: Icons.desktop_windows_outlined,
            title: unpaired
                ? context.uiText('Pasangkan PC', 'Pair your PC')
                : state.pc.isEmpty
                ? context.uiText('PC yang dipasangkan', 'Paired desktop')
                : state.pc,
            value: connectionText(context, state),
            onTap: unpaired
                ? () => unawaited(context.router.push<void>(const PairRoute()))
                : () => showPcDetails(context),
          ),
          ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
            minTileHeight: 56,
            leading: const Icon(Icons.translate),
            title: Text(context.uiText('Bahasa', 'Language')),
            // Half the row at most: large text must leave the title its room.
            trailing: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width / 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      context.uiText('Bahasa Indonesia', 'English'),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const LanguageButton(),
                ],
              ),
            ),
          ),
          _Item(
            icon: dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
            title: context.uiText('Tampilan', 'Appearance'),
            value: dark
                ? context.uiText('Gelap', 'Dark')
                : context.uiText('Terang', 'Light'),
            onTap: () => context.read<ThemeCubit>().toggle(
              WidgetsBinding.instance.platformDispatcher.platformBrightness,
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.title,
    this.value = '',
    this.onTap,
  });
  final IconData icon;
  final String title, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ListTile(
      minTileHeight: 56,
      enabled: onTap != null,
      leading: Icon(icon),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted),
              ),
            ),
          Icon(Icons.chevron_right, color: muted),
        ],
      ),
      onTap: onTap,
    );
  }
}
