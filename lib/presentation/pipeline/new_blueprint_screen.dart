import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';

/// "Blueprint baru": the PC starts a writer session that interviews the
/// owner; its questions then arrive on the phone.
@RoutePage()
class NewBlueprintScreen extends StatefulWidget {
  const NewBlueprintScreen({super.key});

  @override
  State<NewBlueprintScreen> createState() => _NewBlueprintScreenState();
}

class _NewBlueprintScreenState extends State<NewBlueprintScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  String _platform = 'web-responsive';
  List<String> _agent = const [];

  /// The PC's rule for blueprint names (project_docs::valid_name).
  static final _valid = RegExp(r'^[\p{L}\p{N} _-]{1,80}$', unicode: true);

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  String? get _nameProblem {
    final name = _name.text.trim();
    if (name.isEmpty) return null;
    return _valid.hasMatch(name)
        ? null
        : context.uiText(
            'Hanya huruf, angka, spasi, - dan _',
            'Letters, digits, spaces, - and _ only',
          );
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    final ok = await runPipelineAction(
      context,
      PipelineCaps.interview,
      PipelineAction('spec_create', {
        'name': name,
        'description': _description.text.trim(),
        'platform': _platform,
        'agent': _agent.first,
      }, key: 'spec_create'),
      label: context.uiText('Blueprint baru', 'New blueprint'),
      success: context.uiText(
        'Interview dimulai. Pertanyaan agen akan muncul di sini.',
        'Interview started. The agent\'s questions will appear here.',
      ),
    );
    if (!ok || !mounted) return;
    context.router.pop();
    context.openBlueprint(name);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final busy = state.busy.contains('spec_create');
    final valid =
        _name.text.trim().isNotEmpty &&
        _nameProblem == null &&
        _description.text.trim().length >= 20 &&
        _agent.isNotEmpty;
    final platforms = [
      (
        'web-responsive',
        context.uiText('Web responsif', 'Responsive web'),
        Icons.devices,
      ),
      ('web-desktop', context.uiText('Web desktop', 'Desktop web'), Icons.web),
      (
        'desktop',
        context.uiText('Aplikasi desktop', 'Desktop app'),
        Icons.desktop_windows_outlined,
      ),
      (
        'mobile',
        context.uiText('Aplikasi mobile', 'Mobile app'),
        Icons.phone_iphone,
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(context.uiText('Blueprint baru', 'New blueprint')),
      ),
      bottomNavigationBar: StickyBar(
        note: context.uiText(
          'Agen berjalan di PC dan bertanya satu per satu (paling banyak 9 pertanyaan).',
          'The agent runs on the PC and asks one question at a time (at most 9).',
        ),
        children: [
          FilledButton(
            onPressed: !state.canAct(PipelineCaps.interview) || busy || !valid
                ? null
                : () => unawaited(_create()),
            child: BusyLabel(
              context.uiText('Mulai interview', 'Start the interview'),
              busy: busy,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const PipelineNotices(),
          FieldLabel(context.uiText('Nama', 'Name')),
          TextField(
            controller: _name,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'billing-v3',
              errorText: _nameProblem,
            ),
          ),
          FieldLabel(
            context.uiText('Deskripsi', 'Description'),
            hint: context.uiText(
              'Apa yang ingin dibangun dan untuk siapa (minimal 20 karakter).',
              'What to build and for whom (at least 20 characters).',
            ),
          ),
          TextField(
            controller: _description,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
          ),
          FieldLabel(context.uiText('Target platform', 'Target platform')),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.8,
            children: [
              for (final (id, label, icon) in platforms)
                ChoiceChip(
                  avatar: Icon(icon, size: 18),
                  label: SizedBox(width: double.infinity, child: Text(label)),
                  selected: _platform == id,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _platform = id),
                ),
            ],
          ),
          FieldLabel(context.uiText('Agen yang menulis', 'Writing agent')),
          AgentChips(
            selected: _agent,
            onChanged: (v) => setState(() => _agent = v),
          ),
        ],
      ),
    );
  }
}
