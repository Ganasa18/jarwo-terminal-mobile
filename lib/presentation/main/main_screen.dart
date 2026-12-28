import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/waiting.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_drawer.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';

/// Chat · Work · GitHub · More. Each tab has its own page stack, so
/// switching tabs keeps its pages, scroll position and drafts.
@RoutePage()
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();

  /// The session drawer, from any page inside the tabs.
  static void openDrawer(BuildContext context) =>
      context.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
}

class _MainScreenState extends State<MainScreen> {
  final _scaffold = GlobalKey<ScaffoldState>();

  bool get _onTop => ModalRoute.of(context)?.isCurrent ?? false;

  void _back() {
    if (!context.goBack(_scaffold.currentState)) {
      unawaited(SystemNavigator.pop());
    }
  }

  /// The PC lists the session to restore: open it once the tabs are built.
  void _restoreWhenListed(String? id, TerminalState terminal) {
    if (id == null || terminal.session(id) == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && id == context.read<ShellCubit>().state.restoreId) {
        if (_onTop) context.openSession(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final shell = context.watch<ShellCubit>().state;
    _restoreWhenListed(shell.restoreId, terminal);
    final waiting = waitingFor(
      context,
      terminal,
      context.watch<PipelineCubit>().state,
      DateTime.now().millisecondsSinceEpoch,
    ).length;
    final pulls = context.select<GithubCubit, int>((g) => g.state.needsYou);
    return BackButtonListener(
      // Before the router, which would pop a page under an open drawer.
      onBackButtonPressed: () async {
        if (!_onTop) return false;
        _back();
        return true;
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: AutoTabsRouter.builder(
          routes: [
            AppRouter.homeTab(),
            AppRouter.workTab(),
            AppRouter.githubTab(),
            AppRouter.moreTab(),
          ],
          builder: (context, pages, tabs) => Scaffold(
            key: _scaffold,
            drawer: const SessionDrawer(),
            drawerEdgeDragWidth: 24,
            drawerEnableOpenDragGesture: !shell.chatOpen,
            body: IndexedStack(
              index: tabs.activeIndex,
              children: [
                for (final (i, page) in pages.indexed)
                  // Offstage tabs keep their state but stop ticking.
                  TickerMode(enabled: i == tabs.activeIndex, child: page),
              ],
            ),
            bottomNavigationBar: shell.chatOpen
                ? null
                : NavigationBar(
                    selectedIndex: tabs.activeIndex,
                    onDestinationSelected: context.showTab,
                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,
                    destinations: [
                      NavigationDestination(
                        icon: const Icon(Icons.chat_bubble_outline),
                        selectedIcon: const Icon(Icons.chat_bubble),
                        label: context.uiText('Chat', 'Chat'),
                      ),
                      NavigationDestination(
                        icon: Badge(
                          isLabelVisible: waiting > 0,
                          label: Text('$waiting'),
                          child: const Icon(Icons.checklist),
                        ),
                        label: context.uiText('Pekerjaan', 'Work'),
                      ),
                      NavigationDestination(
                        icon: Badge(
                          isLabelVisible: pulls > 0,
                          label: Text('$pulls'),
                          child: const Icon(Icons.merge),
                        ),
                        label: 'GitHub',
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.more_horiz),
                        label: context.uiText('Lainnya', 'More'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
