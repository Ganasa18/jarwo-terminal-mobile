import 'dart:async';
import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/design_screens_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/ui_manifest.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/document_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/review_sheets.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

class _DocRow extends StatelessWidget {
  const _DocRow({
    required this.name,
    required this.file,
    required this.subtitle,
  });
  final String name, file, subtitle;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    onTap: () => readDocument(context, name, file),
    child: Row(
      children: [
        const Icon(Icons.description_outlined),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(file, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => readDocument(context, name, file),
          child: Text(context.uiText('Baca', 'Read')),
        ),
      ],
    ),
  );
}

class PrdMaterial extends StatelessWidget {
  const PrdMaterial({super.key, required this.name, required this.spec});
  final String name;
  final BlueprintSpec? spec;

  @override
  Widget build(BuildContext context) {
    final files = spec?.files ?? const <BlueprintFile>[];
    final prd = files.where((f) => f.file == 'PRD.md').firstOrNull;
    final others = files.where((f) => f.file != 'PRD.md').toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DocRow(
            name: name,
            file: 'PRD.md',
            subtitle: prd == null ? '' : agoText(context, prd.modifiedMs),
          ),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final f in others)
                  ActionChip(
                    avatar: const Icon(Icons.article_outlined, size: 16),
                    label: Text(f.file),
                    onPressed: () => readDocument(context, name, f.file),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class FlowMaterial extends StatelessWidget {
  const FlowMaterial({super.key, required this.name, required this.p});
  final String name;
  final PipelineSnapshot p;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DocRow(
            name: name,
            file: 'USER_FLOW.md',
            subtitle: context.uiText(
              '${p.flows.length} alur',
              '${p.flows.length} flows',
            ),
          ),
          const SizedBox(height: 8),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final (i, f) in p.flows.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.accent.withValues(alpha: .18),
                      child: Text(
                        f.code,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      f.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      context.uiText('${f.steps} langkah', '${f.steps} steps'),
                    ),
                  ),
                ],
                if (p.flows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      context.uiText(
                        'Belum ada alur di USER_FLOW.md.',
                        'No flow in USER_FLOW.md yet.',
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (p.diagrams.isNotEmpty &&
              context.select<PipelineCubit, bool>(
                (c) => c.state.can(PipelineCaps.diagram),
              )) ...[
            const SizedBox(height: 12),
            Text(
              context.uiText(
                'Diagram alur dari pemilik',
                'Flow diagrams from the owner',
              ),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final (i, d) in p.diagrams.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.account_tree_outlined),
                      title: Text(flowDiagramLabel(name, d)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.router.push(
                        FlowDiagramRoute(blueprint: name, diagram: d),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ] else if (p.diagrams.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                context.uiText(
                  'Diagram yang diedit pemilik di PC: ${p.diagrams.join(', ')}',
                  'Diagrams the owner edited on the PC: ${p.diagrams.join(', ')}',
                ),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class UiMaterial extends StatelessWidget {
  const UiMaterial({
    super.key,
    required this.name,
    required this.p,
    required this.writer,
  });
  final String name, writer;
  final PipelineSnapshot p;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final online = state.canAct(PipelineCaps.review);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  p.design.isEmpty
                      ? context.uiText(
                          'Belum ada desain terhubung',
                          'No design linked yet',
                        )
                      : context.uiText(
                          'Desain "${p.design}"',
                          'Design "${p.design}"',
                        ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(
                onPressed: online
                    ? () => unawaited(showLinkDesign(context, name: name, p: p))
                    : null,
                child: Text(context.uiText('Ganti desain', 'Change design')),
              ),
            ],
          ),
          if (p.design.isNotEmpty)
            // Another design starts over, without the old one's pictures.
            BlocProvider(
              key: ValueKey((state.root, p.design)),
              create: (context) {
                final cubit = DesignScreensCubit(
                  context.read<PipelineCubit>().api,
                  root: state.root,
                  name: name,
                );
                unawaited(cubit.watch());
                return cubit;
              },
              child: _DesignScreens(p),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: online
                    ? () => unawaited(
                        showDesignRequest(
                          context,
                          name: name,
                          p: p,
                          writer: writer,
                        ),
                      )
                    : null,
                icon: const Icon(Icons.brush_outlined, size: 18),
                label: Text(
                  context.uiText(
                    'Minta agen buat desain',
                    'Ask an agent to design',
                  ),
                ),
              ),
              if (p.ui.status != 'disetujui' && p.ui.status != 'dilewati')
                OutlinedButton.icon(
                  onPressed: online ? () => unawaited(_skip(context)) : null,
                  icon: const Icon(Icons.skip_next_outlined, size: 18),
                  label: Text(
                    context.uiText('Lewati review UI', 'Skip the UI review'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _skip(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.uiText('Lewati review UI?', 'Skip the UI review?')),
        content: Text(
          context.uiText(
            'Untuk proyek tanpa layar (CLI, backend). Issue dibuat tanpa desain.',
            'For projects without screens (CLI, backend). Issues are made without a design.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(context.uiText('Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(context.uiText('Lewati', 'Skip')),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await runPipelineAction(
      context,
      PipelineCaps.review,
      PipelineAction('pipeline_review_skip', {
        'name': name,
        'stage': 'ui',
      }, key: 'skip:ui'),
      label: context.uiText('Lewati review UI', 'Skip the UI review'),
      success: context.uiText('Review UI dilewati.', 'UI review skipped.'),
    );
  }
}

/// The design's screens as pictures, and the flows they cover.
class _DesignScreens extends StatelessWidget {
  const _DesignScreens(this.p);
  final PipelineSnapshot p;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final design = context.watch<DesignScreensCubit>().state;
    if (design is Loading<UiManifest>) {
      return SizedBox(
        height: 120,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 14),
            Text(
              context.uiText(
                'PC sedang menyiapkan gambar layar',
                'The PC is preparing the screens',
              ),
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }
    final manifest = design is Ready<UiManifest> ? design.data : null;
    final screens = manifest?.screens ?? const <UiScreen>[];
    if (screens.isEmpty) {
      return Text(
        design is Failed<UiManifest>
            ? uiErrorText(context, design.error)
            : context.uiText(
                'Desain belum punya layar.',
                'The design has no screens yet.',
              ),
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }
    final ready = screens.where((s) => s.path.isNotEmpty).length;
    final covered = {for (final s in screens) ...s.flows};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 232,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: screens.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _ScreenThumb(
              screen: screens[i],
              image: screens[i].path.isEmpty
                  ? null
                  : context.read<DesignScreensCubit>().image(screens[i].path),
            ),
          ),
        ),
        if (manifest!.drawing)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(value: ready / screens.length),
                const SizedBox(height: 6),
                Text(
                  context.uiText(
                    '$ready dari ${screens.length} layar siap',
                    '$ready of ${screens.length} screens ready',
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        if (p.flows.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            context.uiText('CAKUPAN ALUR', 'FLOW COVERAGE'),
            style: TextStyle(
              fontSize: 11,
              letterSpacing: .7,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final f in p.flows)
                Pill(
                  '${f.code} ${f.name}',
                  covered.contains(f.code) ? AppColors.done : AppColors.ask,
                  icon: covered.contains(f.code) ? Icons.check : Icons.remove,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ScreenThumb extends StatelessWidget {
  const _ScreenThumb({required this.screen, required this.image});
  final UiScreen screen;
  final Future<Uint8List?>? image;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ratio = screen.width > 0 && screen.height > 0
        ? screen.width / screen.height
        : 390 / 844;
    Widget placeholder() => Container(
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.phone_iphone, color: scheme.onSurfaceVariant),
    );
    return SizedBox(
      width: 200 * ratio,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: image == null
                    ? placeholder()
                    : FutureBuilder<Uint8List?>(
                        future: image,
                        builder: (context, snap) {
                          final bytes = snap.data;
                          if (bytes == null) return placeholder();
                          return GestureDetector(
                            onTap: () => _full(context, bytes),
                            child: Image.memory(
                              bytes,
                              fit: BoxFit.cover,
                              width: double.infinity,
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            screen.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  void _full(BuildContext context, Uint8List bytes) => unawaited(
    context.router.push<void>(
      DesignImageRoute(title: screen.name, bytes: bytes),
    ),
  );
}
