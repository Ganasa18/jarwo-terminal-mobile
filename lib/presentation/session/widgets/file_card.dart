import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/attachment.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/file_transfer_service.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// What a page can do with the files it shows.
class FileActions {
  const FileActions({
    required this.session,
    required this.transfers,
    required this.onUse,
  });

  final String session;
  final FileTransfers transfers;

  /// Puts a file that is on the PC into the message box.
  final void Function(SharedFile file) onUse;

  Future<void> open(BuildContext context, SharedFile file) =>
      _show(context, file, share: false);

  /// Sharing one that is not here yet downloads it first.
  Future<void> share(BuildContext context, SharedFile file) async {
    if (await transfers.download(session, file) == null || !context.mounted) {
      return;
    }
    await _show(context, file, share: true);
  }

  Future<void> _show(
    BuildContext context,
    SharedFile file, {
    required bool share,
  }) async {
    try {
      await transfers.show(file, share: share);
    } on Object catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  void download(SharedFile file) =>
      unawaited(transfers.download(session, file));
}

/// Opening an app's file installs it, after Android asked the owner.
String _openLabel(BuildContext context, SharedFile file) =>
    fileLook(file.name) == FileLook.app
    ? context.uiText('Pasang', 'Install')
    : context.uiText('Buka', 'Open');

String fileSizeText(BuildContext context, int bytes) => fileSize(
  bytes,
  indonesian: context.interfaceLanguage == InterfaceLanguage.indonesian,
);

/// The kind of a file as an icon on a quiet ground of its colour.
class FileBadge extends StatelessWidget {
  const FileBadge(this.name, {super.key, this.size = 42});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (icon, color) = switch (fileLook(name)) {
      FileLook.sheet => (
        Icons.table_chart_outlined,
        Color(dark ? 0xff79cca4 : 0xff23754f),
      ),
      FileLook.pdf => (
        Icons.picture_as_pdf_outlined,
        Color(dark ? 0xffef8282 : 0xffb52b39),
      ),
      FileLook.document => (
        Icons.description_outlined,
        Color(dark ? 0xff8fbde6 : 0xff316d9d),
      ),
      FileLook.slides => (
        Icons.slideshow_outlined,
        Color(dark ? 0xffd9ba6d : 0xff805c0d),
      ),
      FileLook.archive => (
        Icons.folder_zip_outlined,
        Color(dark ? 0xffc497d8 : 0xff85519b),
      ),
      FileLook.picture => (
        Icons.image_outlined,
        Color(dark ? 0xff7fcacb : 0xff267879),
      ),
      FileLook.app => (Icons.android, Color(dark ? 0xff79cca4 : 0xff23754f)),
      FileLook.video => (
        Icons.movie_outlined,
        Color(dark ? 0xff7fcacb : 0xff267879),
      ),
      FileLook.text => (
        Icons.article_outlined,
        Color(dark ? 0xffc9c9d1 : 0xff55555f),
      ),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(size * .27),
      ),
      child: Icon(icon, size: size * .54, color: color),
    );
  }
}

/// A file on the PC: what it is, how far its download is, and the one thing
/// to do next. Held or tapped before it is here, it offers the rest.
class FileCard extends StatelessWidget {
  const FileCard(this.file, this.actions, {super.key, this.boxed = true});

  final SharedFile file;
  final FileActions actions;

  /// A box of its own in the chat; a plain row in the list of files.
  final bool boxed;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: actions.transfers,
    builder: (context, _) {
      final scheme = Theme.of(context).colorScheme;
      final transfer = actions.transfers.state(file);
      final (:state, :got, :total) = (
        state: transfer.state,
        got: transfer.got,
        total: transfer.total,
      );
      final saved = state == TransferState.saved;
      final radius = BorderRadius.circular(16);
      return SelectionContainer.disabled(
        child: Material(
          color: boxed ? scheme.surfaceContainerLow : Colors.transparent,
          shape: !boxed
              ? null
              : RoundedRectangleBorder(
                  side: BorderSide(color: scheme.outlineVariant),
                  borderRadius: radius,
                ),
          child: InkWell(
            borderRadius: boxed ? radius : null,
            onTap: () => saved
                ? unawaited(actions.open(context, file))
                : showFileOptions(context, file, actions),
            onLongPress: () => showFileOptions(context, file, actions),
            child: Padding(
              padding: EdgeInsets.fromLTRB(boxed ? 12 : 16, 10, 6, 10),
              child: Row(
                children: [
                  FileBadge(file.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _about(context, transfer),
                          maxLines: state == TransferState.failed ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: state == TransferState.failed
                                ? scheme.error
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        if (state == TransferState.running)
                          Padding(
                            padding: const EdgeInsets.only(top: 7, right: 8),
                            child: FileProgress(total == 0 ? 0 : got / total),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  _act(context, state),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  String _about(BuildContext context, Transfer transfer) {
    String size(int bytes) => fileSizeText(context, bytes);
    final Transfer(:state, :got, :total) = transfer;
    if (state == TransferState.running) {
      return got == 0
          ? context.uiText('Mengunduh…', 'Downloading…')
          : context.uiText(
              'Mengunduh ${size(got)} dari ${size(total)}',
              'Downloading ${size(got)} of ${size(total)}',
            );
    }
    if (state == TransferState.failed) {
      return uiErrorText(context, transfer.error ?? '');
    }
    if (boxed) {
      return state == TransferState.saved
          ? context.uiText('Tersimpan di Unduhan', 'Saved in Downloads')
          : size(file.size);
    }
    return [
      size(file.size),
      if (file.at > 0) fileTime(context, file.at),
      if (state == TransferState.saved)
        context.uiText('sudah di HP', 'on this phone'),
    ].join(' · ');
  }

  Widget _act(BuildContext context, TransferState state) => switch (state) {
    TransferState.saved when boxed => TextButton(
      onPressed: () => unawaited(actions.open(context, file)),
      child: Text(_openLabel(context, file)),
    ),
    TransferState.saved => IconButton(
      tooltip: _openLabel(context, file),
      onPressed: () => unawaited(actions.open(context, file)),
      icon: const Icon(Icons.open_in_new, size: 22),
    ),
    TransferState.running => IconButton(
      tooltip: context.uiText('Batalkan', 'Cancel'),
      onPressed: () => actions.transfers.cancel(file),
      icon: const Icon(Icons.close, size: 22),
    ),
    TransferState.failed => IconButton(
      tooltip: context.uiText('Coba lagi', 'Try again'),
      onPressed: () => actions.download(file),
      icon: const Icon(Icons.refresh, size: 22),
    ),
    TransferState.none => IconButton(
      tooltip: context.uiText('Unduh ke HP', 'Download to phone'),
      onPressed: () => actions.download(file),
      icon: const Icon(Icons.download_outlined, size: 22),
    ),
  };
}

class FileProgress extends StatelessWidget {
  const FileProgress(this.value, {super.key});
  final double value;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 4,
        // ignore: deprecated_member_use
        year2023: true,
        color: color,
        backgroundColor: color.withValues(alpha: .14),
      ),
    );
  }
}

/// "21.40", with the day when it was not today.
String fileTime(BuildContext context, int ms) {
  final at = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  final id = context.interfaceLanguage == InterfaceLanguage.indonesian;
  String two(int n) => n.toString().padLeft(2, '0');
  final time = '${two(at.hour)}${id ? '.' : ':'}${two(at.minute)}';
  if (DateUtils.isSameDay(at, now)) return time;
  final day = id
      ? '${two(at.day)}/${two(at.month)}'
      : '${at.year}-${two(at.month)}-${two(at.day)}';
  return '$day $time';
}

void showFileOptions(
  BuildContext context,
  SharedFile file,
  FileActions actions,
) {
  final saved = actions.transfers.state(file).state == TransferState.saved;
  unawaited(
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) {
        Widget option(IconData icon, String label, VoidCallback onTap) =>
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(icon),
              title: Text(label, style: const TextStyle(fontSize: 15.5)),
              onTap: () {
                Navigator.pop(sheet);
                onTap();
              },
            );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Row(
                    children: [
                      FileBadge(file.name),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              file.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (file.size > 0)
                              Text(
                                [
                                  fileSizeText(sheet, file.size),
                                  if (file.at > 0) fileTime(sheet, file.at),
                                ].join(' · '),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Theme.of(
                                    sheet,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (saved)
                  option(
                    Icons.open_in_new,
                    _openLabel(sheet, file),
                    () => unawaited(actions.open(context, file)),
                  )
                else
                  option(
                    Icons.download_outlined,
                    sheet.uiText('Unduh ke HP', 'Download to phone'),
                    () => actions.download(file),
                  ),
                option(
                  Icons.share_outlined,
                  sheet.uiText('Bagikan', 'Share'),
                  () => unawaited(actions.share(context, file)),
                ),
                option(
                  Icons.add_comment_outlined,
                  sheet.uiText('Pakai lagi di pesan', 'Use in a message'),
                  () => actions.onUse(file),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Files the owner sent, inside their message.
class SentFiles extends StatelessWidget {
  const SentFiles(this.files, this.actions, {super.key});

  final List<SharedFile> files;
  final FileActions? actions;

  @override
  Widget build(BuildContext context) => SelectionContainer.disabled(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final file in files)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: actions == null
                ? null
                : () => showFileOptions(context, file, actions!),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FileBadge(file.name, size: 34),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (file.size > 0)
                          Text(
                            fileSizeText(context, file.size),
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// A file in the message box: its size, or how much of it was sent.
class FileChip extends StatelessWidget {
  const FileChip(this.file, {super.key, required this.onRemove});

  final PendingFile file;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 178,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.fromLTRB(9, 8, 4, 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          FileBadge(file.name, size: 36),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (file.progress case final progress?)
                  Padding(
                    padding: const EdgeInsets.only(top: 7, bottom: 5, right: 8),
                    child: FileProgress(progress),
                  )
                else
                  Text(
                    fileSizeText(context, file.size),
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
          SizedBox.square(
            dimension: 36,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: context.uiText('Lepas file', 'Remove file'),
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 17),
            ),
          ),
        ],
      ),
    );
  }
}
