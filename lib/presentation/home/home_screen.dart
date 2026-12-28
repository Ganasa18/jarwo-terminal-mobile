import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/banner/connection_banner.dart';
import 'package:jarwo_terminal_mobile/core/components/label/section_label.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/language_button.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/new_session_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_tile.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

@RoutePage()
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TerminalCubit>().state;
    final scheme = Theme.of(context).colorScheme;
    final unpaired = state.phase == ConnectionPhase.unpaired;
    final recent = [...state.sessions.where((s) => s.alive)]
      // By start, newest first: output must not reorder the list.
      ..sort(bySessionStart);
    return Scaffold(
      appBar: shellAppBar(
        context,
        title: 'Chat',
        actions: const [LanguageButton()],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            ConnectionBanner(state),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                children: [
                  if (unpaired || recent.isEmpty) ...[
                    Icon(
                      unpaired
                          ? Icons.qr_code_scanner
                          : Icons.chat_bubble_outline,
                      size: 32,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      unpaired
                          ? context.uiText('Pasangkan PC Anda', 'Pair your PC')
                          : context.uiText(
                              'Belum ada sesi yang dibuka',
                              'No session open',
                            ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      unpaired
                          ? context.uiText(
                              'Pindai QR dari Jarwo Terminal di PC untuk mengawasi agen dari HP.',
                              'Scan the QR code from Jarwo Terminal on your PC to supervise agents from your phone.',
                            )
                          : state.connected
                          ? context.uiText(
                              'Lanjutkan sesi yang berjalan atau mulai tugas baru di PC.',
                              'Continue a running session or start a new task on your PC.',
                            )
                          : context.uiText(
                              'Sesi muncul setelah PC tersambung lagi.',
                              'Sessions appear once your PC reconnects.',
                            ),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (unpaired)
                    FilledButton.icon(
                      onPressed: () => unawaited(
                        context.router.push<void>(const PairRoute()),
                      ),
                      icon: const Icon(Icons.qr_code_scanner),
                      label: Text(context.uiText('Pasangkan', 'Pair')),
                    )
                  else ...[
                    FilledButton.icon(
                      onPressed: state.connected
                          ? () => unawaited(showNewSession(context))
                          : null,
                      icon: const Icon(Icons.add),
                      label: Text(context.uiText('Sesi baru', 'New session')),
                    ),
                    if (recent.isNotEmpty) ...[
                      SectionLabel(
                        context.uiText('SESI BERJALAN', 'RUNNING SESSIONS'),
                      ),
                      SessionGroups(sessions: recent, state: state, limit: 5),
                      TextButton(
                        onPressed: () => MainScreen.openDrawer(context),
                        child: Text(
                          context.uiText('Semua sesi', 'All sessions'),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
