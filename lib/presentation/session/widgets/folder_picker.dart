import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/folder/folder_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pc_folder.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// Search folders across the PC's workspaces, or walk into one; only folders
/// inside a workspace are offered (Buddy refuses any other).
Future<PcFolder?> pickFolder(BuildContext context, TerminalCubit client) =>
    showModalBottomSheet<PcFolder>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => BlocProvider(
        create: (_) => FolderCubit(client),
        child: const _FolderPicker(),
      ),
    );

class _FolderPicker extends StatefulWidget {
  const _FolderPicker();

  @override
  State<_FolderPicker> createState() => _FolderPickerState();
}

class _FolderPickerState extends State<_FolderPicker> {
  final _query = TextEditingController();
  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final folders = context.read<FolderCubit>();
    final state = context.watch<FolderCubit>().state;
    final searching = _query.text.trim().isNotEmpty;
    final here = state.here;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .82,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => here == null || searching
                      ? Navigator.pop(context)
                      : folders.up(),
                  icon: Icon(
                    here == null || searching ? Icons.close : Icons.arrow_back,
                  ),
                ),
                Expanded(
                  child: Text(
                    context.uiText('Pilih folder', 'Choose a folder'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: 8),
            if (folders.canBrowse)
              TextField(
                controller: _query,
                onChanged: (value) {
                  setState(() {});
                  folders.search(value);
                },
                decoration: InputDecoration(
                  hintText: context.uiText(
                    'Cari folder di PC',
                    'Search folders on your PC',
                  ),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searching
                      ? IconButton(
                          onPressed: () {
                            _query.clear();
                            folders.search('');
                            setState(() {});
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                ),
              )
            else
              Text(
                context.uiText(
                  'Cari dan telusuri folder memerlukan Buddy PC terbaru.',
                  'Searching and browsing folders requires an update to Buddy on your PC.',
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 10),
            if (!searching && here != null)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _Crumb('Workspace', onTap: () => folders.open(null)),
                    for (final f in state.trail) ...[
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      _Crumb(
                        f.name,
                        current: f == here,
                        onTap: () => folders.open(f),
                      ),
                    ],
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
              child: Text(
                searching
                    ? context.uiText(
                        'HASIL DI WORKSPACE PC',
                        'PC WORKSPACE RESULTS',
                      )
                    : here == null
                    ? 'WORKSPACE'
                    : 'SUBFOLDER',
                style: TextStyle(
                  fontSize: 11.5,
                  letterSpacing: .6,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (state.loading) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: state.error != null
                  ? Center(
                      child: Text(
                        uiErrorText(context, state.error!),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : state.items.isEmpty && !state.loading
                  ? Center(
                      child: Text(
                        searching
                            ? context.uiText(
                                'Tidak ada folder yang cocok.',
                                'No matching folders.',
                              )
                            : context.uiText(
                                'Tidak ada subfolder.',
                                'No subfolders.',
                              ),
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.separated(
                      itemCount: state.items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 2),
                      itemBuilder: (context, i) {
                        final f = state.items[i];
                        return _FolderRow(
                          f,
                          query: searching ? _query.text.trim() : '',
                          showParent: searching || here == null,
                          // A search result is picked; a listed one opened.
                          onTap: searching
                              ? () => Navigator.pop(context, f)
                              : folders.canBrowse
                              ? () => folders.open(f)
                              : () => Navigator.pop(context, f),
                          onPick: () => Navigator.pop(context, f),
                        );
                      },
                    ),
            ),
            if (here != null && !searching) ...[
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => Navigator.pop(context, here),
                child: Text(
                  context.uiText(
                    'Pakai folder “${here.name}”',
                    'Use “${here.name}”',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Crumb extends StatelessWidget {
  const _Crumb(this.label, {required this.onTap, this.current = false});

  final String label;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: current ? null : onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: current ? FontWeight.w600 : FontWeight.w400,
          color: current
              ? Theme.of(context).colorScheme.onSurface
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class _FolderRow extends StatelessWidget {
  const _FolderRow(
    this.folder, {
    required this.query,
    required this.showParent,
    required this.onTap,
    required this.onPick,
  });

  final PcFolder folder;
  final String query;
  final bool showParent;
  final VoidCallback onTap, onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtitle = showParent
        ? (folder.parent.isNotEmpty ? folder.parent : folder.path)
        : '';
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        onLongPress: onPick,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
          child: Row(
            children: [
              Icon(
                folder.branch.isNotEmpty
                    ? Icons.folder_special_outlined
                    : Icons.folder_outlined,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _highlight(context, folder.name),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (folder.branch.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    folder.branch,
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              Icon(
                query.isEmpty ? Icons.chevron_right : Icons.check,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The name with the searched part marked.
  Widget _highlight(BuildContext context, String name) {
    const style = TextStyle(fontSize: 15);
    final at = query.isEmpty
        ? -1
        : name.toLowerCase().indexOf(query.toLowerCase());
    if (at < 0) return Text(name, style: style);
    final mark = Theme.of(context).colorScheme.primary.withValues(alpha: .25);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: name.substring(0, at)),
          TextSpan(
            text: name.substring(at, at + query.length),
            style: TextStyle(backgroundColor: mark),
          ),
          TextSpan(text: name.substring(at + query.length)),
        ],
      ),
      style: style,
    );
  }
}
