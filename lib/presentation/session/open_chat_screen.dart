import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/session_screen.dart';

/// A single route for the currently selected conversation.
@RoutePage()
class OpenChatScreen extends StatefulWidget {
  const OpenChatScreen({super.key});

  @override
  State<OpenChatScreen> createState() => _OpenChatScreenState();
}

class _OpenChatScreenState extends State<OpenChatScreen> {
  /// The first prompt for [_promptFor], taken from the shell once. A page
  /// built again for the same session must not send it twice.
  String _promptFor = '', _prompt = '';
  bool _send = false;

  @override
  Widget build(BuildContext context) {
    final active = context.watch<ShellCubit>().state.active;
    final state = context.watch<TerminalCubit>().state;
    // A restored session opens only once the PC lists it again.
    final session = active.isEmpty ? null : state.session(active);
    if (session == null) {
      _promptFor = '';
      _prompt = '';
      _send = false;
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: Center(
          child: Text(
            context.uiText(
              'Sesi belum tersedia di PC.',
              'Session unavailable on the PC.',
            ),
          ),
        ),
      );
    }
    if (_promptFor != session.id) {
      _promptFor = session.id;
      final (prompt, send) = context.read<ShellCubit>().takeInitialPrompt(
        session.id,
      );
      _prompt = prompt;
      _send = send;
    }
    return SessionScreen(
      key: ValueKey(session.id),
      id: session.id,
      initialPrompt: _prompt,
      sendInitialPrompt: _send,
      onMenu: () => MainScreen.openDrawer(context),
    );
  }
}
