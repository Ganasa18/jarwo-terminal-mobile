import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/photos/photos_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/photos/photos_state.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/photos/photos_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/photo_strip.dart';

/// The + sheet: what can go with the message. [room] is how many pictures
/// still fit; [note] says why something here is not available.
Future<void> showAddSheet(
  BuildContext context, {
  required PhotosRepository photos,
  required int room,
  required bool canAttach,
  required bool canAttachFiles,
  required String note,
  required void Function(String method) onImage,
  required void Function(List<int> ids) onPhotos,
  required VoidCallback onFile,
}) {
  final theme = Theme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: theme.brightness == Brightness.dark
        ? theme.colorScheme.surfaceContainer
        : null,
    builder: (_) => _AddSheet(
      photos: photos,
      room: room,
      canAttach: canAttach,
      canAttachFiles: canAttachFiles,
      note: note,
      onImage: onImage,
      onPhotos: onPhotos,
      onFile: onFile,
    ),
  );
}

class _AddSheet extends StatefulWidget {
  const _AddSheet({
    required this.photos,
    required this.room,
    required this.canAttach,
    required this.canAttachFiles,
    required this.note,
    required this.onImage,
    required this.onPhotos,
    required this.onFile,
  });

  final PhotosRepository photos;
  final int room;
  final bool canAttach, canAttachFiles;
  final String note;
  final void Function(String method) onImage;
  final void Function(List<int> ids) onPhotos;
  final VoidCallback onFile;

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  late final _cubit = PhotosCubit(widget.photos, room: widget.room);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_cubit.refresh()),
    );
    if (widget.canAttach) unawaited(_cubit.load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_cubit.close());
    super.dispose();
  }

  void _close(VoidCallback then) {
    Navigator.pop(context);
    then();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 14),
      child: BlocBuilder<PhotosCubit, PhotosState>(
        bloc: _cubit,
        builder: (context, state) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.canAttach) ...[
              _heading(context, state),
              PhotoStrip(
                cubit: _cubit,
                state: state,
                photos: widget.photos,
                onCamera: () => _close(() => widget.onImage('takePhoto')),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 4),
            ],
            _Line(
              Icons.upload_file_outlined,
              context.uiText('Unggah file', 'Upload a file'),
              detail: context.uiText(
                'Word, Excel, PDF, teks. Maksimal 25 MB',
                'Word, Excel, PDF, text. Up to 25 MB',
              ),
              onTap: widget.canAttachFiles ? () => _close(widget.onFile) : null,
            ),
            _Line(
              Icons.content_paste_outlined,
              context.uiText('Tempel gambar', 'Paste a picture'),
              onTap: widget.canAttach
                  ? () => _close(() => widget.onImage('pasteImage'))
                  : null,
            ),
            if (widget.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                child: Text(
                  widget.note,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            // Always in its place once there are photos: appearing at the
            // first tap, it would push the strip away under the finger.
            if (state.readable && state.photos.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: FilledButton(
                  onPressed: state.picked.isEmpty
                      ? null
                      : () => _close(() => widget.onPhotos(state.picked)),
                  child: Text(_add(context, state.picked.length)),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  static String _add(BuildContext context, int count) => count == 0
      ? context.uiText('Pilih foto', 'Choose photos')
      : context.uiText(
          'Tambahkan $count foto',
          count == 1 ? 'Add 1 photo' : 'Add $count photos',
        );

  Widget _heading(BuildContext context, PhotosState state) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 8, 6),
    child: Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: context.uiText('Foto terbaru', 'Recent photos'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (widget.room == 0 || state.picked.isNotEmpty)
                  TextSpan(
                    text: widget.room == 0
                        ? context.uiText('   Sudah penuh', '   Already full')
                        : context.uiText(
                            '   ${state.picked.length} dari ${widget.room}',
                            '   ${state.picked.length} of ${widget.room}',
                          ),
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
        TextButton(
          onPressed: () => _close(() => widget.onImage('pickImages')),
          child: Text(
            context.uiText('Buka galeri', 'Open gallery'),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.label, {this.detail = '', required this.onTap});

  final IconData icon;
  final String label, detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    enabled: onTap != null,
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    horizontalTitleGap: 18,
    leading: Icon(
      icon,
      color: onTap == null ? null : Theme.of(context).colorScheme.onSurface,
    ),
    title: Text(label, style: const TextStyle(fontSize: 16)),
    subtitle: detail.isEmpty
        ? null
        : Text(detail, style: const TextStyle(fontSize: 13)),
  );
}
