import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/feature_test.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/file_transfer_service.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/workspace_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/test_list.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_switch.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// Every test of the chosen workspace, whoever asked for it: what runs now
/// with its screens, then what came out.
class QaView extends StatefulWidget {
  const QaView({super.key});

  @override
  State<QaView> createState() => _QaViewState();
}

class _QaViewState extends State<QaView> {
  TestFeed? _feed;

  /// Tests that a chat had done in a VM, by that chat.
  final _chats = <String, QaFeed>{};

  void _follow(String root) {
    if (root == (_feed?.root ?? '')) return;
    final old = _feed;
    _feed = root.isEmpty
        ? null
        : TestFeed.workspace(context.read<TerminalCubit>(), root);
    if (old != null) {
      // The tree still listens to it during this build.
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  void dispose() {
    _feed?.dispose();
    for (final feed in _chats.values) {
      feed.dispose();
    }
    super.dispose();
  }

  /// Puts text in the message box of the chat that asked for the test, once
  /// the page that sent it is closed. Null: that chat is gone.
  ValueChanged<String>? _draft(String session) =>
      context.read<TerminalCubit>().state.session(session) == null
      ? null
      : (text) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.openSession(session, initialPrompt: text);
        });

  void _openRun(TestFeed feed, FeatureTest run, String project) {
    final client = context.read<TerminalCubit>();
    // The report is a file of that session.
    final readable =
        client.state.session(run.session) != null &&
        client.state.capabilities.contains('files_v1');
    unawaited(
      context.router.push<void>(
        TestWatchRoute(
          feed: feed,
          id: run.id,
          project: project,
          files: readable
              ? FileActions(
                  session: run.session,
                  transfers: FileTransfers.of(client),
                  onUse: (_) {},
                )
              : null,
          draft: _draft(run.session),
        ),
      ),
    );
  }

  Future<void> _openChatTest(Json run, String root) async {
    final parent = text(run, 'parent'), id = text(run, 'id');
    final client = context.read<TerminalCubit>();
    final feed = _chats.putIfAbsent(parent, () => QaFeed(client, parent, () {}))
      ..merge(run);
    final tester = await context.router.push<bool>(
      QaDetailRoute(feed: feed, id: id, cwd: root, draft: _draft(parent)),
    );
    if (tester == true && mounted) {
      unawaited(context.router.push<void>(SessionRoute(id: id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final root = context.select<PipelineCubit, String>((p) => p.state.root);
    _follow(root);
    final feed = _feed;
    // With another tab in front, live tests are not asked for.
    final visible = TickerMode.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && feed == _feed) feed?.watching = visible;
    });
    final project = workspaceName(context, terminal, root);
    return Scaffold(
      appBar: shellAppBar(
        context,
        title: context.uiText('Pekerjaan', 'Work'),
        subtitle: root.isEmpty
            ? connectionText(context, terminal)
            : '$project / ${connectionText(context, terminal)}',
        onTitle: terminal.workspaces.length < 2
            ? null
            : () => unawaited(pickWorkspace(context)),
        titleTooltip: context.uiText('Pilih proyek', 'Choose a project'),
        bottom: workSwitch(context, WorkView.qa),
      ),
      body: feed == null
          ? _message(context, terminal, null)
          : ListenableBuilder(
              listenable: feed,
              builder: (context, _) => RefreshIndicator(
                onRefresh: feed.refresh,
                child: feed.loaded && !feed.empty
                    ? TestList(
                        feed: feed,
                        onRun: (run) => _openRun(feed, run, project),
                        onChatTest: (run) =>
                            unawaited(_openChatTest(run, root)),
                        onCard: (name, id) => unawaited(
                          context.router.push<void>(
                            CardTestRoute(name: name, id: id),
                          ),
                        ),
                      )
                    : _message(context, terminal, feed),
              ),
            ),
    );
  }

  /// Nothing to list, and why.
  Widget _message(
    BuildContext context,
    TerminalState terminal,
    TestFeed? feed,
  ) {
    final l = context.interfaceLanguage;
    final empty = feed != null && feed.loaded;
    final Widget child;
    if (empty) {
      child = EmptyMessage(
        l.text(
          'Belum ada uji.\nMinta agen menguji sebuah fitur dari chat.',
          'No tests yet.\nAsk an agent to test a feature from chat.',
        ),
        icon: Icons.science_outlined,
      );
    } else if (!terminal.connected) {
      child = EmptyMessage(
        l.text(
          'Uji muncul setelah PC tersambung.',
          'Tests appear once your PC is connected.',
        ),
        icon: Icons.science_outlined,
      );
    } else if (!terminal.capabilities.contains(TestFeed.listCapability)) {
      child = EmptyMessage(
        l.text(
          'Perbarui Jarwo Terminal di PC untuk melihat daftar uji di sini. '
              'Uji yang diminta dari chat tetap tampil di chat itu.',
          'Update Jarwo Terminal on the PC to list its tests here. Tests '
              'asked for in a chat still show in that chat.',
        ),
        icon: Icons.update,
      );
    } else if (feed?.error != null) {
      child = EmptyMessage(
        uiErrorText(context, feed!.error!),
        icon: Icons.error_outline,
      );
    } else {
      child = const Center(child: CircularProgressIndicator());
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 64, 16, 24),
      children: [
        child,
        if (empty)
          Center(
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
              onPressed: () => context.showTab(chatTab),
              child: Text(l.text('Buka chat', 'Open chat')),
            ),
          ),
      ],
    );
  }
}
