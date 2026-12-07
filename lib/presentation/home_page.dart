import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/terminal_cubit.dart';
import '../l10n/interface_language.dart';
import '../theme/terminal_theme.dart';
import 'new_session_sheet.dart';
import 'hook_permission_card.dart';
import 'pair_page.dart';
import 'session_page.dart';
import 'widgets.dart';
import 'token_usage.dart';

enum _Filter { all, running, ended }

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onToggleTheme, this.languageButton});
  final VoidCallback onToggleTheme;
  final Widget? languageButton;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _pair() => Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => const PairPage()));

  bool _matches(TerminalSession s, TerminalState state) {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    return [
      s.title,
      s.detail,
      s.projectName,
      s.branch,
      s.cwd,
      state.agent(s.agent)?.name ?? s.agent,
    ].any((v) => v.toLowerCase().contains(query));
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<TerminalCubit, TerminalState>(
    listenWhen: (a, b) => b.error != null && a.error != b.error && b.connected,
    listener: (context, state) => showFailure(context, state.error!),
    builder: (context, state) {
      final client = context.read<TerminalCubit>();
      final sessions = state.sessions.where((s) => _matches(s, state));
      int recent(TerminalSession a, TerminalSession b) =>
          b.lastMs.compareTo(a.lastMs);
      final asking =
          sessions.where((s) => s.alive && s.status == 'ask').toList()
            ..sort(recent);
      final running =
          sessions
              .where((s) => !state.isFinished(s) && s.status != 'ask')
              .toList()
            ..sort(recent);
      final ended = sessions.where(state.isFinished).toList()..sort(recent);
      final alive = state.sessions.where((s) => s.alive).length;
      final active = state.sessions.where((s) => !state.isFinished(s)).length;
      final showLive = _filter != _Filter.ended;
      final showEnded = _filter != _Filter.running;
      final empty =
          (!showLive || asking.isEmpty && running.isEmpty) &&
          (!showEnded || ended.isEmpty);

      return Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: Row(
            children: [
              Image.asset('assets/brand/jarwo.png', width: 28, height: 28),
              const SizedBox(width: 10),
              const Text('Jarwo Terminal', style: TextStyle(fontSize: 20)),
            ],
          ),
          actions: [
            ?widget.languageButton,
            IconButton(
              onPressed: widget.onToggleTheme,
              tooltip: context.uiText('Ganti tema', 'Change theme'),
              icon: const Icon(Icons.brightness_6_outlined),
            ),
          ],
        ),
        floatingActionButton: state.connected
            ? FloatingActionButton.extended(
                onPressed: () => showNewSession(context),
                icon: const Icon(Icons.add),
                label: Text(context.uiText('Sesi baru', 'New session')),
              )
            : null,
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              if (state.connected) {
                client.refresh();
              } else {
                await client.retryNow();
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                _PcCard(
                  state,
                  alive: alive,
                  onTap: state.phase == ConnectionPhase.unpaired
                      ? _pair
                      : () => _pcDetails(client, state),
                ),
                if (state.phase != ConnectionPhase.unpaired) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: context.uiText(
                          'Cari sesi',
                          'Search sessions',
                        ),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () =>
                                    setState(() => _search.clear()),
                                icon: const Icon(Icons.close, size: 18),
                              ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                    child: Wrap(
                      spacing: 6,
                      children: [
                        for (final (filter, label) in [
                          (_Filter.all, context.uiText('Semua', 'All')),
                          (
                            _Filter.running,
                            context.uiText(
                              'Berjalan $active',
                              'Active $active',
                            ),
                          ),
                          (
                            _Filter.ended,
                            context.uiText('Selesai', 'Finished'),
                          ),
                        ])
                          ChoiceChip(
                            label: Text(label),
                            selected: _filter == filter,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => setState(() => _filter = filter),
                          ),
                      ],
                    ),
                  ),
                  if (showLive && asking.isNotEmpty) ...[
                    _Group(context.uiText('BUTUH JAWABAN', 'NEEDS A REPLY')),
                    for (final s in asking) _removable(s, state, client),
                  ],
                  if (showLive && running.isNotEmpty) ...[
                    _Group(context.uiText('BERJALAN', 'ACTIVE')),
                    for (final s in running) _removable(s, state, client),
                  ],
                  if (showEnded && ended.isNotEmpty) ...[
                    _Group(context.uiText('SELESAI', 'FINISHED')),
                    for (final s in ended) _removable(s, state, client),
                  ],
                  if (empty)
                    EmptyMessage(
                      _search.text.isNotEmpty
                          ? context.uiText(
                              'Tidak ada sesi yang cocok.',
                              'No matching sessions.',
                            )
                          : _filter == _Filter.ended && state.connected
                          ? context.uiText(
                              'Belum ada jawaban selesai atau sesi yang berhenti.',
                              'No finished replies or stopped sessions yet.',
                            )
                          : state.connected
                          ? context.uiText(
                              'Belum ada sesi. Ketuk “Sesi baru” untuk memulai di PC.',
                              'No sessions yet. Tap “New session” to start one on your PC.',
                            )
                          : context.uiText(
                              'Daftar sesi muncul setelah PC tersambung.',
                              'Sessions appear once your PC is connected.',
                            ),
                    ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );

  /// Swipe left (or long-press) to delete, when the PC supports it.
  Widget _removable(
    TerminalSession s,
    TerminalState state,
    TerminalCubit client,
  ) {
    final canForget = state.capabilities.contains('forget');
    final row = _SessionRow(
      s,
      state,
      onLongPress: canForget
          ? () => unawaited(confirmForgetSession(context, client, s))
          : null,
    );
    final permission = state.permissionFor(s.id);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        if (permission != null && permission.options.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(64, 0, 20, 8),
            child: HookPermissionCard(
              key: ValueKey(permission.permissionId),
              permission: permission,
              agentName: state.agent(s.agent)?.name ?? s.agent,
              compact: true,
            ),
          ),
      ],
    );
    if (!canForget) return content;
    return Dismissible(
      key: ValueKey('session-${s.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmForgetSession(context, client, s),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Theme.of(context).colorScheme.errorContainer,
        child: Icon(
          Icons.delete_outline,
          color: Theme.of(context).colorScheme.onErrorContainer,
        ),
      ),
      child: content,
    );
  }

  void _pcDetails(TerminalCubit client, TerminalState state) {
    final duration = state.sessions.fold<int>(
      0,
      (sum, s) => sum + (s.lastMs - s.startedMs).clamp(0, 1 << 53),
    );
    final handoffs = state.sessions.fold<int>(
      0,
      (sum, s) => sum + (s.chain.length - 1).clamp(0, 10000),
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                state.pc,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(state.url, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 16),
              Row(
                children: [
                  _Metric(
                    '${state.sessions.length}',
                    sheetContext.uiText('Sesi', 'Sessions'),
                  ),
                  const SizedBox(width: 8),
                  _Metric(
                    '${(duration / 3600000).toStringAsFixed(1)} '
                    '${sheetContext.uiText('j', 'h')}',
                    sheetContext.uiText('Rentang sesi', 'Session time'),
                  ),
                  const SizedBox(width: 8),
                  _Metric(
                    '$handoffs',
                    sheetContext.uiText('Pindah agen', 'Handoffs'),
                  ),
                ],
              ),
              if (state.capabilities.contains('tokens')) ...[
                SectionLabel(
                  sheetContext.uiText('TOKEN 30 HARI', 'TOKENS IN 30 DAYS'),
                  trailing: sheetContext.uiText(
                    'semua CLI di PC',
                    'all PC CLIs',
                  ),
                ),
                TokenSummary(client),
              ] else ...[
                SectionLabel(
                  sheetContext.uiText('PEMAKAIAN', 'USAGE'),
                  trailing: sheetContext.uiText('dari PC', 'from PC'),
                ),
                if (state.usage.isEmpty)
                  Text(
                    sheetContext.uiText(
                      'Data pemakaian belum tersedia dari PC.',
                      'Usage data is unavailable from your PC.',
                    ),
                    style: const TextStyle(fontSize: 12),
                  )
                else
                  for (final u in state.usage) _UsageRow(u, state),
              ],
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  unawaited(client.retryNow());
                },
                child: Text(
                  sheetContext.uiText('Sambungkan ulang', 'Reconnect'),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _pair();
                },
                child: Text(
                  sheetContext.uiText('Pasangkan PC lain', 'Pair another PC'),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  unawaited(client.forget());
                },
                child: Text(
                  sheetContext.uiText(
                    'Lupakan pairing di HP',
                    'Forget this PC on your phone',
                  ),
                ),
              ),
              Text(
                sheetContext.uiText(
                  'Untuk mencabut token sepenuhnya, hapus HP ini dari Remote HP di Buddy.',
                  'To revoke the token, remove this phone from Remote HP in Buddy.',
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PcCard extends StatelessWidget {
  const _PcCard(this.state, {required this.alive, required this.onTap});
  final TerminalState state;
  final int alive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unpaired = state.phase == ConnectionPhase.unpaired;
    final count = state.sessions.length;
    final subtitle = state.connected
        ? context.uiText(
            'Tersambung · $alive berjalan · $count sesi',
            'Connected · $alive active · $count ${count == 1 ? 'session' : 'sessions'}',
          )
        : unpaired
        ? context.uiText(
            'Pindai QR dari Buddy di PC',
            'Scan a QR code from Buddy on your PC',
          )
        : state.error == null
        ? context.uiText('Menyambungkan kembali…', 'Reconnecting…')
        : uiErrorText(context, state.error!);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                if (unpaired)
                  Icon(Icons.qr_code_scanner, color: scheme.primary)
                else if (state.connected)
                  Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: JarwoColors.done,
                    ),
                  )
                else
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unpaired
                            ? context.uiText(
                                'Pasangkan PC Anda',
                                'Pair your PC',
                              )
                            : state.pc.isEmpty
                            ? 'PC'
                            : state.pc,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11.5,
        letterSpacing: .7,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

String _ago(BuildContext context, int ms) {
  if (ms <= 0) return '';
  final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inMinutes < 1) return context.uiText('sekarang', 'now');
  if (d.inHours < 1) return '${d.inMinutes}m';
  if (d.inDays < 1) return '${d.inHours}${context.uiText('j', 'h')}';
  if (d.inDays == 1) return context.uiText('kemarin', 'yesterday');
  return '${d.inDays}${context.uiText('h', 'd')}';
}

class _SessionRow extends StatelessWidget {
  const _SessionRow(this.session, this.state, {this.onLongPress});
  final TerminalSession session;
  final TerminalState state;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = session;
    final color = !s.alive
        ? scheme.onSurfaceVariant
        : s.status == 'ask'
        ? JarwoColors.ask
        : s.status == 'busy'
        ? JarwoColors.working
        : JarwoColors.done;
    final label = !s.alive || s.status == 'done'
        ? context.uiText('Sesi berhenti', 'Session stopped')
        : state.hasFinishedReply(s)
        ? context.uiText('Selesai menjawab', 'Reply finished')
        : switch (s.status) {
            'ask' => context.uiText('Jawab', 'Reply needed'),
            'busy' => context.uiText('Bekerja', 'Working'),
            _ => context.uiText('Siap menerima pesan', 'Ready for a message'),
          };
    final projectName = s.projectName;
    final chain = s.chain.isEmpty ? [s.agent] : s.chain;

    return Opacity(
      opacity: s.alive ? 1 : .72,
      child: InkWell(
        onLongPress: onLongPress,
        onTap: () => Navigator.of(
          context,
        ).push<void>(MaterialPageRoute(builder: (_) => SessionPage(id: s.id))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AgentBadge(
                id: chain.last,
                profile: state.agent(chain.last),
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            projectName.isEmpty ? s.title : projectName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _ago(context, s.lastMs),
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    if (s.detail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        s.detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '● $label',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
                          ),
                        ),
                        if (chain.length > 1) ...[
                          const SizedBox(width: 6),
                          for (final id in chain.take(chain.length - 1))
                            Padding(
                              padding: const EdgeInsets.only(right: 3),
                              child: AgentBadge(
                                id: id,
                                profile: state.agent(id),
                                size: 16,
                              ),
                            ),
                        ],
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            s.branch,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    ),
  );
}

class _UsageRow extends StatelessWidget {
  const _UsageRow(this.usage, this.state);
  final Json usage;
  final TerminalState state;
  @override
  Widget build(BuildContext context) {
    final id = text(usage, 'agent');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AgentBadge(id: id, profile: state.agent(id)),
      title: Text(
        state.agent(id)?.name ?? id,
        style: const TextStyle(fontSize: 13),
      ),
      subtitle: Text(
        context.uiText(
          '5 jam: ${usage['fiveHour'] ?? '—'}% · minggu: ${usage['week_percent'] ?? '—'}%',
          '5 hours: ${usage['fiveHour'] ?? '—'}% · week: ${usage['week_percent'] ?? '—'}%',
        ),
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}
