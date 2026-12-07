import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/pipeline_cubit.dart';
import '../bloc/terminal_cubit.dart';
import '../domain/pipeline.dart';
import '../l10n/interface_language.dart';
import 'home_overview.dart';
import 'home_page.dart';
import 'pipeline/blueprint_list.dart';

/// Beranda · Sesi · Pipeline. Each tab keeps its scroll and state.
class ShellPage extends StatefulWidget {
  const ShellPage({
    super.key,
    required this.onToggleTheme,
    this.languageButton,
  });
  final VoidCallback onToggleTheme;
  final Widget? languageButton;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final pipeline = context.watch<PipelineCubit>().state;
    final asking = terminal.sessions
        .where((s) => s.alive && s.status == 'ask')
        .length;
    final owner =
        pipeline.questions.length +
        pipeline.blueprints
            .where((b) => reviewStages.any((s) => b.status(s) == 'seri'))
            .length;
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeOverview(
            onTab: (tab) => setState(() => _tab = tab),
            onToggleTheme: widget.onToggleTheme,
            languageButton: widget.languageButton,
          ),
          HomePage(
            onToggleTheme: widget.onToggleTheme,
            languageButton: widget.languageButton,
          ),
          const BlueprintListPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (tab) => setState(() => _tab = tab),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: context.uiText('Beranda', 'Home'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: asking > 0,
              label: Text('$asking'),
              child: const Icon(Icons.terminal),
            ),
            label: context.uiText('Sesi', 'Sessions'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: owner > 0,
              label: Text('$owner'),
              child: const Icon(Icons.account_tree_outlined),
            ),
            selectedIcon: const Icon(Icons.account_tree),
            label: 'Pipeline',
          ),
        ],
      ),
    );
  }
}
