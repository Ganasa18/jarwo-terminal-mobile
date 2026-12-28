import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_player.dart';
import 'package:video_player/video_player.dart';

/// A test recording over the whole phone, playing on where the card was.
@RoutePage()
class QaPlayerScreen extends StatelessWidget {
  const QaPlayerScreen({super.key, required this.player});
  final VideoPlayerController player;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(child: Center(child: QaPlayer(player, fullscreen: true))),
  );
}
