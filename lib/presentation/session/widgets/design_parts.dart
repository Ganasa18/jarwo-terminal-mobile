import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';

/// What the owner can do with a design: put words in the composer (they
/// still press send), or send a revision request typed in the sheet.
class DesignActions {
  const DesignActions({required this.fill, required this.send});

  final void Function(String text) fill;
  final Future<void> Function(String text) send;
}

String designKind(BuildContext context, DesignSet set) => set.isResult
    ? context.uiText('Hasil', 'Result')
    : context.uiText('Rancangan', 'Proposal');

/// A PNG from the PC, with a retry when it did not come.
class DesignPng extends StatefulWidget {
  const DesignPng(
    this.images,
    this.path, {
    super.key,
    this.fit = BoxFit.contain,
  });

  final ChatImages images;
  final String path;
  final BoxFit fit;

  @override
  State<DesignPng> createState() => _DesignPngState();
}

class _DesignPngState extends State<DesignPng> {
  late Future<Uint8List?> _bytes = widget.images.load(widget.path);

  @override
  void didUpdateWidget(DesignPng old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) _bytes = widget.images.load(widget.path);
  }

  @override
  Widget build(BuildContext context) {
    final cached = widget.images.cached(widget.path);
    if (cached != null) return _image(cached);
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(
            child: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        final bytes = snap.data;
        if (bytes != null) return _image(bytes);
        return Center(
          child: IconButton(
            tooltip: context.uiText('Muat ulang gambar', 'Reload image'),
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                setState(() => _bytes = widget.images.retry(widget.path)),
          ),
        );
      },
    );
  }

  Widget _image(Uint8List bytes) => Image.memory(
    bytes,
    fit: widget.fit,
    alignment: Alignment.topCenter,
    gaplessPlayback: true,
  );
}

/// Minta revisi / Setujui for a mockup.
class DesignDecision extends StatelessWidget {
  const DesignDecision({
    super.key,
    required this.set,
    required this.screen,
    required this.actions,
    this.dark = false,
    this.region,
    this.theme = '',
  });

  final DesignSet set;
  final int screen;
  final DesignActions actions;
  final bool dark;

  /// The area the owner marked on the screen, sent with a revision.
  final DesignRegion? region;
  final String theme;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () => unawaited(
            _revise(
              context,
              set,
              screen,
              actions,
              region: region,
              theme: theme,
            ),
          ),
          child: Text(
            region == null
                ? context.uiText('Minta revisi', 'Request changes')
                : context.uiText('Revisi area ini', 'Revise this area'),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: FilledButton(
          onPressed: () {
            // Into the composer: the owner still presses send.
            actions.fill('${set.label} disetujui, lanjut implementasi.');
            if (ModalRoute.of(context)?.isCurrent == true &&
                Navigator.of(context).canPop() &&
                dark) {
              Navigator.of(context).pop();
            }
          },
          child: Text(context.uiText('Setujui', 'Approve')),
        ),
      ),
    ],
  );
}

Future<void> _revise(
  BuildContext context,
  DesignSet set,
  int screen,
  DesignActions actions, {
  DesignRegion? region,
  String theme = '',
}) async {
  final name = set.screens.isEmpty ? '' : set.screens[screen].name;
  final text = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ReviseSheet(set: set, screen: name),
  );
  if (text == null || text.trim().isEmpty) return;
  var where = name.isEmpty ? '' : ', layar "$name"';
  if (region != null && set.screens.isNotEmpty) {
    where += ', ${region.describe(set.screens[screen].image(theme))}';
  }
  await actions.send('Revisi untuk ${set.label}$where: ${text.trim()}');
}

class _ReviseSheet extends StatefulWidget {
  const _ReviseSheet({required this.set, required this.screen});

  final DesignSet set;
  final String screen;

  @override
  State<_ReviseSheet> createState() => _ReviseSheetState();
}

class _ReviseSheetState extends State<_ReviseSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final set = widget.set;
    final target = widget.screen.isEmpty ? set.title : widget.screen;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        8,
        18,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${context.uiText('Revisi', 'Revision')} · $target',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Text(
            '${designKind(context, set)} "${set.title}" v${set.version}',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: context.uiText(
                'Apa yang perlu diubah?',
                'What should change?',
              ),
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.uiText('Batal', 'Cancel')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _text.text.trim().isEmpty
                      ? null
                      : () => Navigator.pop(context, _text.text),
                  child: Text(context.uiText('Kirim ke agen', 'Send to agent')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
