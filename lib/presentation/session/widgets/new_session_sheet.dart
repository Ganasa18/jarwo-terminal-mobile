import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/badge/agent_badge.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/agent_profile.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pc_folder.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/folder_picker.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';

Future<void> showNewSession(BuildContext context) async {
  final result = await showModalBottomSheet<(String, String, bool)>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _NewSessionSheet(),
  );
  if (result != null && context.mounted) {
    context.openSession(
      result.$1,
      initialPrompt: result.$2,
      sendInitialPrompt: result.$3,
    );
  }
}

/// The CLIs Buddy found, one entry per CLI: installs of the same CLI (native
/// and npm, two node versions) are its versions, newest first.
List<List<AgentProfile>> agentGroups(List<AgentProfile> agents) {
  final groups = <String, List<AgentProfile>>{};
  for (final a in agents) {
    final name = a.name.isEmpty ? a.id : a.name;
    (groups[name.toLowerCase()] ??= []).add(a);
  }
  for (final group in groups.values) {
    group.sort((a, b) {
      final byVersion = _compareVersions(b.version, a.version);
      if (byVersion != 0) return byVersion;
      // Same version: the native install before one run through node.
      return (a.runtime == 'native' ? 0 : 1) - (b.runtime == 'native' ? 0 : 1);
    });
  }
  return groups.values.toList();
}

int _compareVersions(String a, String b) {
  List<int> parts(String v) => [
    for (final p in RegExp(r'\d+').allMatches(v)) int.parse(p[0]!),
  ];
  final x = parts(a), y = parts(b);
  for (var i = 0; i < x.length && i < y.length; i++) {
    if (x[i] != y[i]) return x[i] - y[i];
  }
  return x.length - y.length;
}

bool _loggedOut(AgentProfile a) => a.login['state'] == 'missing';

class _NewSessionSheet extends StatefulWidget {
  const _NewSessionSheet();

  @override
  State<_NewSessionSheet> createState() => _NewSessionSheetState();
}

class _NewSessionSheetState extends State<_NewSessionSheet> {
  final _prompt = TextEditingController();
  AgentProfile? _agent;
  PcFolder? _folder;
  bool _starting = false;

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    final client = context.read<TerminalCubit>();
    try {
      final session = await client.spawn(_agent!.id, _folder!.path);
      if (mounted) {
        Navigator.pop(context, (
          session.id,
          _prompt.text,
          client.state.capabilities.contains('rpc'),
        ));
      }
    } on Object catch (e) {
      if (mounted) {
        showFailure(context, e);
        setState(() => _starting = false);
      }
    }
  }

  Future<void> _pickFolder() async {
    final folder = await pickFolder(context, context.read<TerminalCubit>());
    if (folder != null && mounted) setState(() => _folder = folder);
  }

  Future<void> _pickVersion(List<AgentProfile> group) async {
    final picked = await showModalBottomSheet<AgentProfile>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => _Versions(group, current: _agent),
    );
    if (picked != null && mounted) setState(() => _agent = picked);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<TerminalCubit, TerminalState>(
    builder: (context, state) {
      final scheme = Theme.of(context).colorScheme;
      final groups = agentGroups(state.agents);
      final group = _agent == null
          ? null
          : groups.firstWhere(
              (g) => g.any((a) => a.id == _agent!.id),
              orElse: () => [_agent!],
            );
      return Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.uiText(
                  'Sesi baru di ${state.pc}',
                  'New session on ${state.pc}',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _label(context, context.uiText('AGEN', 'AGENT')),
                      if (groups.isEmpty)
                        EmptyMessage(
                          context.uiText(
                            'Belum ada agen dari PC. Tarik beranda untuk memindai ulang.',
                            'No agents found on your PC. Pull down on the home screen to scan again.',
                          ),
                        )
                      else
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.7,
                          children: [
                            for (final g in groups)
                              _AgentCard(
                                g.first,
                                selected: group == g,
                                shown: group == g ? _agent! : g.first,
                                onTap: _starting
                                    ? null
                                    : () => setState(() => _agent = g.first),
                              ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      if (group != null && group.length > 1)
                        _Row(
                          label: context.uiText('Versi', 'Version'),
                          value: _version(_agent!),
                          action: context.uiText(
                            '${group.length - 1} lainnya',
                            '${group.length - 1} more',
                          ),
                          onTap: _starting ? null : () => _pickVersion(group),
                        ),
                      _Row(
                        label: 'Folder',
                        value:
                            _folder?.name ??
                            context.uiText(
                              'Pilih folder di PC',
                              'Choose a folder on your PC',
                            ),
                        badge: _folder?.branch ?? '',
                        action: _folder == null
                            ? context.uiText('Pilih', 'Choose')
                            : context.uiText('Ganti', 'Change'),
                        muted: _folder == null,
                        onTap: _starting ? null : _pickFolder,
                      ),
                      TextField(
                        controller: _prompt,
                        minLines: 2,
                        maxLines: 4,
                        enabled: !_starting,
                        decoration: InputDecoration(
                          hintText: context.uiText(
                            'Pesan pertama (opsional)…',
                            'First message (optional)…',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed:
                    !_starting &&
                        state.connected &&
                        _agent != null &&
                        _folder != null
                    ? _start
                    : null,
                child: Text(
                  _starting
                      ? context.uiText('Memulai…', 'Starting…')
                      : _agent == null
                      ? context.uiText('Pilih agen', 'Choose an agent')
                      : _folder == null
                      ? context.uiText('Pilih folder', 'Choose a folder')
                      : context.uiText(
                          'Mulai di ${_agent!.name}',
                          'Start with ${_agent!.name}',
                        ),
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: _agent != null && _folder != null
                        ? null
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

String _version(AgentProfile a) => [
  if (a.version.isNotEmpty) a.version,
  if (a.runtime.isNotEmpty) a.runtime,
  if (a.nvm) 'nvm',
].join(' · ');

Widget _label(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 11.5,
      letterSpacing: .6,
      fontWeight: FontWeight.w700,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  ),
);

class _AgentCard extends StatelessWidget {
  const _AgentCard(
    this.first, {
    required this.shown,
    required this.selected,
    required this.onTap,
  });

  final AgentProfile first, shown;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final out = _loggedOut(shown);
    return Opacity(
      opacity: out && !selected ? .45 : 1,
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: .14)
            : scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: selected ? scheme.primary : Colors.transparent,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: Row(
              children: [
                AgentBadge(id: shown.id, profile: shown),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shown.name.isEmpty ? shown.id : shown.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        out
                            ? context.uiText('belum login', 'not signed in')
                            : _version(shown),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.action,
    required this.onTap,
    this.badge = '',
    this.muted = false,
  });

  final String label, value, action, badge;
  final bool muted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                color: muted ? scheme.onSurfaceVariant : null,
                              ),
                            ),
                          ),
                          if (badge.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: scheme.outlineVariant,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                badge,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Text(action, style: TextStyle(color: scheme.onSurfaceVariant)),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Every install of one CLI; the list of agents shows only the newest.
class _Versions extends StatelessWidget {
  const _Versions(this.group, {required this.current});

  final List<AgentProfile> group;
  final AgentProfile? current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.uiText(
                'Versi ${group.first.name}',
                '${group.first.name} versions',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              context.uiText(
                'Terdeteksi di PC · login memakai akun PC',
                'Found on your PC · uses your PC account',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < group.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ListTile(
                  tileColor: scheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: Text(
                    i == 0
                        ? context.uiText(
                            '${group[i].version}  · terbaru',
                            '${group[i].version}  · latest',
                          )
                        : group[i].version,
                  ),
                  subtitle: Text(
                    _loggedOut(group[i])
                        ? context.uiText('belum login', 'not signed in')
                        : [
                            group[i].runtime,
                            if (group[i].nvm) 'nvm',
                          ].join(' · '),
                  ),
                  trailing: current?.id == group[i].id
                      ? Icon(Icons.check, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.pop(context, group[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
