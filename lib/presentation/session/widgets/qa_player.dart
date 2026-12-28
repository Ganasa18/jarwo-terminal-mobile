
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';
import 'package:video_player/video_player.dart';

class QaPlayer extends StatelessWidget {
  const QaPlayer(this.player, {required this.fullscreen});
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
                                child: QaPlayer(player, fullscreen: true),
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
