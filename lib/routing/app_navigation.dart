import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

const chatTab = 0, workTab = 1, githubTab = 2, moreTab = 3;

/// Moves that need more than one push. Everything else is
/// `context.router.push(SomeRoute())`. Works from any page, sheet or drawer,
/// and from the root navigator for a tapped notification.
extension AppNavigation on BuildContext {
  TabsRouter? get _tabs =>
      router.root.innerRouterOf<TabsRouter>(MainRoute.name);

  /// The page stack the owner looks at, or null before the tabs are built:
  /// the visible tab's, or the one over the tabs while an item of the inbox is
  /// open there.
  StackRouter? get _stack {
    final tabs = _tabs;
    if (tabs != null &&
        router.root.stack.any((p) => p.name == WorkItemRoute.name)) {
      return router.root;
    }
    return tabs?.stackRouterOfIndex(tabs.activeIndex);
  }

  void showTab(int tab) {
    read<ShellCubit>().cancelRestore();
    _uncover();
    if (tab == _tabs?.activeIndex) {
      // A second tap on the current tab goes back to its first page.
      _stack?.popUntilRoot();
    } else {
      _tabs?.setActiveIndex(tab);
    }
  }

  /// Closes what lies over the tabs.
  void _uncover() {
    if (_tabs != null) router.root.popUntilRouteWithName(MainRoute.name);
  }

  /// Opens the full-screen chat above the current page, so Back returns to
  /// the source. An open chat page is reused for the new session.
  void openSession(
    String id, {
    String initialPrompt = '',
    bool sendInitialPrompt = false,
  }) {
    final shell = read<ShellCubit>();
    final stack = _stack;
    if (stack == null) return shell.openLater(id);
    // The drawer belongs to the shell's scaffold, the outermost one.
    findRootAncestorStateOfType<ScaffoldState>()?.closeDrawer();
    final reuse =
        shell.state.chatOpen &&
        stack.stack.any((p) => p.name == OpenChatRoute.name);
    if (reuse) {
      stack.popUntil((route) => route.settings.name == OpenChatRoute.name);
    }
    final chat = shell.openSession(
      id,
      prompt: initialPrompt,
      send: sendInitialPrompt,
    );
    if (reuse) return;
    unawaited(
      stack
          .push<void>(const OpenChatRoute())
          .then((_) => shell.chatClosed(chat)),
    );
  }

  /// After a session is forgotten: its chat page goes too.
  void closeSession(String id) {
    final shell = read<ShellCubit>();
    if (shell.state.active != id) return;
    if (shell.state.chatOpen) {
      _stack?.removeWhere((route) => route.name == OpenChatRoute.name);
    }
    shell.closeSession(id);
  }

  /// The Work tab with the tasks of the project that has this blueprint.
  void showTasks(String name) {
    final pipeline = read<PipelineCubit>();
    unawaited(pipeline.open(name));
    final shell = read<ShellCubit>()..cancelRestore();
    shell
      ..selectWorkspace(pipeline.state.root)
      ..showWork(WorkView.tasks);
    _uncover();
    final tabs = _tabs?..setActiveIndex(workTab);
    tabs?.stackRouterOfIndex(workTab)?.popUntilRoot();
  }

  /// The blueprint's overview, read again from the PC.
  void openBlueprint(String name) {
    unawaited(read<PipelineCubit>().open(name));
    unawaited(router.push<void>(BlueprintRoute(name: name)));
  }

  /// One page back: closes the drawer, pops the tab's page (which may first
  /// leave a view of its own), returns to Chat. False: leave the app.
  bool goBack(ScaffoldState? shell) {
    if (shell?.isDrawerOpen ?? false) {
      shell!.closeDrawer();
      return true;
    }
    final navigator = _stack?.navigatorKey.currentState;
    if (navigator != null && navigator.canPop()) {
      unawaited(navigator.maybePop());
      return true;
    }
    if (_tabs?.activeIndex == chatTab) return false;
    _tabs?.setActiveIndex(chatTab);
    return true;
  }
}
