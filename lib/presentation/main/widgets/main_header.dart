import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// "Connected", "Reconnecting…" or "Not paired", in the interface language.
String connectionText(BuildContext context, TerminalState state) =>
    switch (state.phase) {
      ConnectionPhase.connected => context.uiText('Tersambung', 'Connected'),
      ConnectionPhase.unpaired => context.uiText(
        'Belum dipasangkan',
        'Not paired',
      ),
      _ when state.syncedMs > 0 => 'Offline',
      _ => context.uiText('Menyambungkan…', 'Connecting…'),
    };

/// The selected workspace's name, or "All workspaces".
String workspaceName(BuildContext context, TerminalState state, String path) {
  for (final w in state.workspaces) {
    if (w.path == path) return w.name.isEmpty ? w.path : w.name;
  }
  return context.uiText('Semua workspace', 'All workspaces');
}

/// The compact header every tab shares: the session drawer button, a
/// title, and the workspace with the connection state under it.
PreferredSizeWidget shellAppBar(
  BuildContext context, {
  required String title,
  String? subtitle,
  VoidCallback? onTitle,
  String? titleTooltip,
  List<Widget> actions = const [],
  PreferredSizeWidget? bottom,
}) {
  final state = context.watch<TerminalCubit>().state;
  final shell = context.watch<ShellCubit>().state;
  return AppBar(
    titleSpacing: 0,
    leading: IconButton(
      tooltip: context.uiText('Daftar sesi', 'Sessions'),
      icon: const Icon(Icons.view_sidebar_outlined),
      onPressed: () => MainScreen.openDrawer(context),
    ),
    title: ShellTitle(
      title: title,
      subtitle:
          subtitle ??
          '${workspaceName(context, state, shell.workspace)} / '
              '${connectionText(context, state)}',
      connected: state.connected,
      onTap: onTitle,
      tooltip: titleTooltip,
    ),
    actions: [...actions, const SizedBox(width: 4)],
    bottom: bottom,
  );
}

class ShellTitle extends StatelessWidget {
  const ShellTitle({
    super.key,
    required this.title,
    required this.subtitle,
    required this.connected,
    this.connection,
    this.showChevron = false,
    this.onTap,
    this.tooltip,
  });
  final String title, subtitle;
  final bool connected;
  final String? connection;
  final bool showChevron;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (onTap != null || showChevron)
                Icon(
                  Icons.expand_more,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: connected ? AppColors.done : AppColors.ask,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: DefaultTextStyle.merge(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: scheme.onSurfaceVariant,
                  ),
                  child: connection == null
                      ? Text(subtitle)
                      : LayoutBuilder(
                          builder: (context, box) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (subtitle.isNotEmpty)
                                Flexible(child: Text(subtitle)),
                              if (subtitle.isNotEmpty) const Text(' / '),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      box.maxWidth *
                                      (subtitle.isEmpty ? 1 : .72),
                                ),
                                child: Text(connection!),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Tooltip(message: tooltip ?? title, child: content),
      ),
    );
  }
}
