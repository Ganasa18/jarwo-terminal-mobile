import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/label/section_label.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';

/// "Pengaturan agen": reviewers per gate, the generator, the worker, and
/// how many tasks run at once. Saved together (pipeline.rs `settings_save`).
@RoutePage()
class AgentSettingsScreen extends StatefulWidget {
  const AgentSettingsScreen({super.key, required this.name});
  final String name;

  @override
  State<AgentSettingsScreen> createState() => _AgentSettingsScreenState();
}

class _AgentSettingsScreenState extends State<AgentSettingsScreen> {
  AgentSettings? _saved;
  AgentSettings? _draft;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final remote = state.snapshot?.settings;
    // Follow the PC until the owner starts editing.
    if (remote != null && (_draft == null || _draft == _saved)) {
      _saved = remote;
      _draft = remote;
    }
    final draft = _draft;
    final saved = _saved;
    final changed = draft != null && saved != null && draft != saved;
    final problem = draft?.problem;
    final busy = state.busy.contains('settings');
    final online = state.canAct(PipelineCaps.control);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.uiText('Pengaturan agen', 'Agent settings')),
      ),
      bottomNavigationBar: draft == null
          ? null
          : StickyBar(
              note:
                  problem ??
                  (changed
                      ? context.uiText(
                          'Ada perubahan belum disimpan.',
                          'There are unsaved changes.',
                        )
                      : null),
              children: [
                FilledButton(
                  onPressed: !online || busy || !changed || problem != null
                      ? null
                      : () => unawaited(_save(draft)),
                  child: BusyLabel(
                    context.uiText('Simpan pengaturan', 'Save settings'),
                    busy: busy,
                  ),
                ),
              ],
            ),
      body: draft == null
          ? ListView(
              children: [
                PipelineNotices(blueprint: widget.name),
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                PipelineNotices(blueprint: widget.name),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: SectionLabel(
                    context.uiText(
                      'REVIEWER PER GERBANG',
                      'REVIEWERS PER GATE',
                    ),
                  ),
                ),
                for (final stage in reviewStages)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.uiText(
                              'Review ${stageLabel(context, stage)}',
                              '${stageLabel(context, stage)} review',
                            ),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            context.uiText(
                              'Kosong = pemilik memutuskan sendiri; atau 2–5 agen.',
                              'Empty = owner decides alone; or 2–5 agents.',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          AgentChips(
                            selected: draft.reviewersFor(stage),
                            max: maxReviewers,
                            onChanged: (v) => setState(
                              () => _draft = draft.copy(
                                reviewers: {...draft.reviewers, stage: v},
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: SectionLabel(context.uiText('PEKERJA', 'WORKERS')),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.uiText('Issue Generator', 'Issue Generator'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        AgentChips(
                          selected: [
                            if (draft.generator.isNotEmpty) draft.generator,
                          ],
                          onChanged: (v) => setState(
                            () => _draft = draft.copy(
                              generator: v.firstOrNull ?? '',
                            ),
                          ),
                        ),
                        const Divider(height: 28),
                        Text(
                          context.uiText('Pengerja tugas', 'Task worker'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        AgentChips(
                          selected: [if (draft.worker.isNotEmpty) draft.worker],
                          onChanged: (v) => setState(
                            () => _draft = draft.copy(
                              worker: v.firstOrNull ?? '',
                            ),
                          ),
                        ),
                        const Divider(height: 28),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.uiText(
                                  'Tugas paralel',
                                  'Parallel tasks',
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton.outlined(
                              tooltip: context.uiText('Kurangi', 'Fewer'),
                              onPressed: draft.parallel > 1
                                  ? () => setState(
                                      () => _draft = draft.copy(
                                        parallel: draft.parallel - 1,
                                      ),
                                    )
                                  : null,
                              icon: const Icon(Icons.remove),
                            ),
                            SizedBox(
                              width: 40,
                              child: Text(
                                '${draft.parallel}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton.outlined(
                              tooltip: context.uiText('Tambah', 'More'),
                              onPressed: draft.parallel < maxParallel
                                  ? () => setState(
                                      () => _draft = draft.copy(
                                        parallel: draft.parallel + 1,
                                      ),
                                    )
                                  : null,
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _save(AgentSettings draft) async {
    final ok = await runPipelineAction(
      context,
      PipelineCaps.control,
      PipelineAction('pipeline_settings_save', {
        'name': widget.name,
        'settings': draft.toJson(),
      }, key: 'settings'),
      label: context.uiText('Pengaturan agen', 'Agent settings'),
      success: context.uiText('Pengaturan tersimpan.', 'Settings saved.'),
    );
    if (ok && mounted) setState(() => _saved = draft);
  }
}
