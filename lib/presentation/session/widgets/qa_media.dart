import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_models.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

String qaTime(int ms) {
  final seconds = ms.clamp(0, 1 << 50) ~/ 1000;
  return [
    (seconds ~/ 60),
    seconds % 60,
  ].map((v) => v.toString().padLeft(2, '0')).join(':');
}

typedef QaFetch = Future<Json> Function(int);

// Older qa_chat_v1 servers omit kind and offset.
Uint8List _bytes(Json r, String kind, int offset, int limit) {
  final data = r['data'];
  if ((r.containsKey('kind') && r['kind'] != kind) ||
      (r.containsKey('offset') && r['offset'] != offset) ||
      data is! String ||
      data.length > ((limit + 2) ~/ 3) * 4) {
    throw const FormatException();
  }
  final bytes = base64Decode(data);
  if (bytes.length > limit) throw const FormatException();
  return bytes;
}

Future<void> downloadRecording(
  File file,
  QaFetch fetch,
  bool Function() closed,
) async {
  final sink = await file.open(mode: FileMode.write);
  try {
    int offset = 0;
    int? total;
    do {
      if (closed()) return;
      final r = await fetch(offset);
      if (closed()) return;
      total ??= number(r, 'size');
      final chunk = _bytes(r, 'video', offset, 384 * 1024);
      if (r['size'] is! int ||
          total != r['size'] ||
          total > 128 * 1024 * 1024 ||
          chunk.isEmpty ||
          offset + chunk.length > total) {
        throw const FormatException();
      }
      await sink.writeFrom(chunk);
      offset += chunk.length;
    } while (offset < total);
  } finally {
    await sink.close();
  }
}

class QaMedia extends StatefulWidget {
  const QaMedia({
    super.key,
    required this.live,
    required this.times,
    required this.fetch,
    this.poster,
    this.square = false,
  });
  final bool live;

  /// Shown until the recording plays.
  final ImageProvider? poster;

  /// Its frame rounds the corners itself.
  final bool square;
  final List<int> times;
  final QaFetch fetch;
  @override
  State<QaMedia> createState() => _QaMediaState();
}

class _QaMediaState extends State<QaMedia> {
  VideoPlayerController? player;
  Timer? timer;
  Directory? folder;
  Uint8List? screen;
  bool busy = false, error = false;
  @override
  void initState() {
    super.initState();
    if (widget.live) timer = Timer(Duration.zero, poll);
  }

  Future<void> poll() async {
    try {
      if (ModalRoute.isCurrentOf(context) == true) {
        final r = await widget.fetch(0);
        final bytes = _bytes(r, 'screen', 0, 2 * 1024 * 1024);
        if ((r['size'] ?? 0) != bytes.length) throw const FormatException();
        if (mounted) {
          setState(() {
            screen = bytes.isEmpty ? null : bytes;
            error = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          screen = null;
          error = true;
        });
      }
    }
    if (mounted) timer = Timer(const Duration(seconds: 2), poll);
  }

  Future<void> play(int ms) async {
    if (busy || widget.live) return;
    setState(() {
      busy = true;
      error = false;
    });
    try {
      if (player == null) {
        folder = await Directory.systemTemp.createTemp('jarwo-qa-');
        final file = File.fromUri(folder!.uri.resolve('run.mp4'));
        await downloadRecording(file, widget.fetch, () => !mounted);
        if (!mounted) return;
        player = VideoPlayerController.file(file);
        await player!.initialize();
      }
      if (!mounted) return;
      await player!.seekTo(Duration(milliseconds: ms));
      if (mounted) await player!.play();
    } catch (_) {
      error = true;
      await release();
    } finally {
      busy = false;
      if (!mounted) {
        await release();
      } else {
        setState(() {});
      }
    }
  }

  Future<void> release() async {
    final old = player;
    final dir = folder;
    player = null;
    folder = null;
    try {
      await old?.dispose();
    } finally {
      try {
        await dir?.delete(recursive: true);
      } on FileSystemException {
        /* OS temp cleanup */
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    if (!busy) unawaited(release());
    super.dispose();
  }

  Widget _cover(BuildContext context, ImageProvider poster) => Stack(
    alignment: Alignment.center,
    fit: StackFit.expand,
    children: [
      Image(
        image: poster,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.expand(),
      ),
      Center(
        child: IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: Colors.black87,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.black87,
            minimumSize: const Size.square(56),
          ),
          tooltip: context.uiText('Putar rekaman', 'Play recording'),
          onPressed: busy ? null : () => play(0),
          icon: busy
              ? const SizedBox.square(
                  dimension: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.play_arrow, size: 32),
        ),
      ),
      if (error && !busy)
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            color: Colors.black87,
            padding: const EdgeInsets.all(8),
            child: Text(
              context.uiText(
                'Rekaman tidak bisa diputar. Ketuk untuk mencoba lagi.',
                'The recording cannot play. Tap to try again.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final p = player;
    final unavailable = Text(
      context.uiText('Pratinjau tidak tersedia', 'Preview unavailable'),
      style: const TextStyle(color: Colors.white),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(widget.square ? 0 : 12),
          child: ColoredBox(
            color: Colors.black,
            child: AspectRatio(
              aspectRatio:
                  p?.value.aspectRatio ??
                  (widget.poster == null ? 16 / 9 : 1.6),
              child: Center(
                child: widget.live
                    ? screen != null
                          ? InteractiveViewer(
                              child: Image.memory(
                                screen!,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) => unavailable,
                              ),
                            )
                          : error
                          ? unavailable
                          : Text(
                              context.uiText(
                                'Menunggu layar penguji…',
                                'Waiting for a screen…',
                              ),
                              style: const TextStyle(color: Colors.white),
                            )
                    : busy && widget.poster == null
                    ? const CircularProgressIndicator()
                    : p != null && !busy
                    ? _Player(p, fullscreen: false)
                    : widget.poster != null
                    ? _cover(context, widget.poster!)
                    : TextButton.icon(
                        onPressed: () => play(0),
                        icon: const Icon(Icons.play_circle_outline, size: 38),
                        label: Text(
                          error
                              ? context.uiText('Coba lagi', 'Try again')
                              : context.uiText(
                                  'Putar rekaman',
                                  'Play recording',
                                ),
                        ),
                      ),
              ),
            ),
          ),
        ),
        if (!widget.live)
          for (final ms in widget.times.toSet())
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: busy ? null : () => play(ms),
                icon: const Icon(Icons.timer_outlined, color: JarwoColors.qa),
                label: Text(
                  [
                    context.uiText('Putar dari', 'Play from'),
                    qaTime(ms),
                  ].join(' '),
                ),
              ),
            ),
      ],
    );
  }
}

class _Player extends StatelessWidget {
  const _Player(this.player, {required this.fullscreen});
  final VideoPlayerController player;
  final bool fullscreen;
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: player.value.aspectRatio,
    child: Stack(
      fit: StackFit.expand,
      children: [
        VideoPlayer(player),
        Align(
          alignment: Alignment.bottomCenter,
          child: ColoredBox(
            color: Colors.black54,
            child: ValueListenableBuilder(
              valueListenable: player,
              builder: (context, v, _) => Row(
                children: [
                  IconButton(
                    color: Colors.white,
                    onPressed: v.isPlaying ? player.pause : player.play,
                    icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow),
                  ),
                  Expanded(
                    child: VideoProgressIndicator(
                      player,
                      allowScrubbing: true,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                  Text(
                    [
                      qaTime(v.position.inMilliseconds),
                      qaTime(v.duration.inMilliseconds),
                    ].join(' / '),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  IconButton(
                    color: Colors.white,
                    onPressed: () {
                      if (fullscreen) {
                        Navigator.pop(context);
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            backgroundColor: Colors.black,
                            body: SafeArea(
                              child: Center(
                                child: _Player(player, fullscreen: true),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    icon: Icon(
                      fullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
