import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/activity/activity_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/home/home_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/more/more_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/task_list_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/open_chat_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_drawer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Chat · Tasks · Activity · More. Each tab has its own navigator, so
/// switching tabs keeps its pages, scroll position and drafts.
class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.onToggleTheme,
    this.languageButton,
    this.themeMode = ThemeMode.system,
  });
  final VoidCallback onToggleTheme;
  final Widget? languageButton;
  final ThemeMode themeMode;

  /// The shell around [context], or null on pages pushed above it.
  static MainScreenState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<MainScreenState>();

  /// The shell's current values; [context] rebuilds when they change.
  static ShellScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>()!;

  @override
  State<MainScreen> createState() => MainScreenState();
}

const chatTab = 0, tasksTab = 1, activityTab = 2, moreTab = 3;

class MainScreenState extends State<MainScreen> {
  static const _activeKey = 'jarwo_terminal.active_session';
  static const _pinnedKey = 'jarwo_terminal.pinned_sessions';

  final _scaffold = GlobalKey<ScaffoldState>();
  final _navigators = List.generate(4, (_) => GlobalKey<NavigatorState>());
  int _tab = chatTab;

  /// The session shown in Chat. Restored only if the PC still lists it.
  String _active = '';
  String _initialPrompt = '';
  bool _sendInitialPrompt = false;
  Set<String> _pinned = {};

  /// A workspace path, or empty for every workspace.
  String _workspace = '';

  // Keep the originating tab and its navigator stack underneath one chat
  // route. Switching sessions in the drawer reuses this route.
  Route<void>? _chatRoute;
  String? _restoreId;

  String get activeSession => _active;
  Set<String> get pinned => _pinned;
  String get workspace => _workspace;
  int get tab => _tab;

  @override
  void initState() {
    super.initState();
    unawaited(_restore());
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final active = prefs.getString(_activeKey) ?? '';
      final pinned = prefs.getStringList(_pinnedKey) ?? const [];
      if (!mounted) return;
      setState(() {
        if (_active.isEmpty && active.isNotEmpty && _tab == chatTab) {
          _restoreId = active;
        }
        _pinned = {..._pinned, ...pinned};
      });
    } on Exception {
      // Without preferences the shell starts with no session open.
    }
  }

  Future<void> _save(void Function(SharedPreferences prefs) write) async {
    try {
      write(await SharedPreferences.getInstance());
    } on Exception {
      // The choice still holds for this app session.
    }
  }

  void openDrawer() => _scaffold.currentState?.openDrawer();

  void showTab(int tab) {
    _restoreId = null;
    if (tab == _tab) {
      // A second tap on the current tab goes back to its first page.
      _navigators[tab].currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() => _tab = tab);
  }

  /// Open above the current page so Back returns to the source.
  void openSession(
    String id, {
    String initialPrompt = '',
    bool sendInitialPrompt = false,
  }) {
    _scaffold.currentState?.closeDrawer();
    _restoreId = null;
    final navigator = _navigators[_tab].currentState!;
    final existing = _chatRoute;
    if (existing != null) {
      navigator.popUntil((route) => route == existing);
    }
    setState(() {
      _active = id;
      _initialPrompt = initialPrompt;
      _sendInitialPrompt = sendInitialPrompt;
    });
    if (existing == null) {
      final route = _chatRoute = CupertinoPageRoute<void>(
        settings: const RouteSettings(name: '/sessions/detail'),
        builder: (_) => const OpenChatScreen(),
      );
      unawaited(
        navigator.push<void>(route).then((_) {
          if (!mounted || _chatRoute != route) return;
          setState(() => _chatRoute = null);
          // Keep the last selection available in More, but don't reopen it
          // on launch after the owner deliberately left the conversation.
          unawaited(_save((prefs) => prefs.remove(_activeKey)));
        }),
      );
    }
    unawaited(_save((prefs) => prefs.setString(_activeKey, id)));
  }

  /// After a session is forgotten: Chat goes back to its empty state.
  void closeSession(String id) {
    if (_active != id) return;
    final route = _chatRoute;
    if (route != null && route.isActive) {
      route.navigator!.removeRoute(route);
    }
    setState(() => _active = '');
    unawaited(_save((prefs) => prefs.remove(_activeKey)));
  }

  void togglePin(String id) {
    setState(() {
      _pinned = {..._pinned};
      if (!_pinned.remove(id)) _pinned.add(id);
    });
    final list = _pinned.toList();
    unawaited(_save((prefs) => prefs.setStringList(_pinnedKey, list)));
  }

  void selectWorkspace(String path) {
    setState(() => _workspace = path);
    if (path.isNotEmpty) context.read<PipelineCubit>().selectRoot(path);
  }

  /// The first prompt is used once, by the page built for that session.
  (String, bool) takeInitialPrompt(String id) {
    if (id != _active) return ('', false);
    final prompt = (_initialPrompt, _sendInitialPrompt);
    _initialPrompt = '';
    _sendInitialPrompt = false;
    return prompt;
  }

  void _back() {
    if (_scaffold.currentState?.isDrawerOpen == true) {
      _scaffold.currentState!.closeDrawer();
      return;
    }
    final navigator = _navigators[_tab].currentState;
    if (navigator != null && navigator.canPop()) {
      unawaited(navigator.maybePop());
    } else if (_tab != chatTab) {
      setState(() => _tab = chatTab);
    } else {
      unawaited(SystemNavigator.pop());
    }
  }

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final restore = _restoreId;
    if (restore != null && terminal.session(restore) != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            restore == _restoreId &&
            ModalRoute.of(context)?.isCurrent == true) {
          openSession(restore);
        }
      });
    }
    final attention = attentionCount(
      terminal,
      context.watch<PipelineCubit>().state,
      DateTime.now().millisecondsSinceEpoch,
    );
    const pages = <Widget>[
      HomeScreen(),
      TaskListScreen(),
      ActivityScreen(),
      MoreScreen(),
    ];
    return ShellScope(
      shell: this,
      tab: _tab,
      active: _active,
      pinned: _pinned,
      workspace: _workspace,
      themeMode: widget.themeMode,
      languageButton: widget.languageButton,
      onToggleTheme: widget.onToggleTheme,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          key: _scaffold,
          drawer: const SessionDrawer(),
          drawerEdgeDragWidth: 24,
          drawerEnableOpenDragGesture: _chatRoute == null,
          body: IndexedStack(
            index: _tab,
            children: [
              for (var i = 0; i < pages.length; i++)
                // Offstage tabs keep their state but stop ticking.
                TickerMode(
                  enabled: i == _tab,
                  child: Navigator(
                    key: _navigators[i],
                    onGenerateRoute: (settings) => MaterialPageRoute<void>(
                      settings: settings,
                      builder: (_) => pages[i],
                    ),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: _chatRoute != null
              ? null
              : NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: showTab,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.chat_bubble_outline),
                      selectedIcon: const Icon(Icons.chat_bubble),
                      label: context.uiText('Chat', 'Chat'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.checklist),
                      label: context.uiText('Tugas', 'Tasks'),
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: attention > 0,
                        label: Text('$attention'),
                        child: const Icon(Icons.notifications_none),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: attention > 0,
                        label: Text('$attention'),
                        child: const Icon(Icons.notifications),
                      ),
                      label: context.uiText('Aktivitas', 'Activity'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.more_horiz),
                      label: context.uiText('Lainnya', 'More'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// What the tabs read from the shell. Every shell rebuild notifies them.
class ShellScope extends InheritedWidget {
  const ShellScope({
    super.key,
    required this.shell,
    required this.tab,
    required this.active,
    required this.pinned,
    required this.workspace,
    required this.themeMode,
    required this.onToggleTheme,
    required this.languageButton,
    required super.child,
  });
  final MainScreenState shell;
  final int tab;
  final String active, workspace;
  final Set<String> pinned;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;
  final Widget? languageButton;

  @override
  bool updateShouldNotify(ShellScope old) =>
      tab != old.tab ||
      active != old.active ||
      workspace != old.workspace ||
      pinned != old.pinned ||
      themeMode != old.themeMode ||
      languageButton != old.languageButton;
}
