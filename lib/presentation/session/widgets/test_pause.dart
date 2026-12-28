
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

class TestPause extends StatelessWidget {
  const TestPause(this.paused, this.set, {super.key});
  final bool paused;
  final ValueChanged<bool>? set;
  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    tooltip: paused
        ? context.uiText('Lanjutkan', 'Resume')
        : context.uiText('Jeda', 'Pause'),
    onPressed: set == null ? null : () => set!(!paused),
    icon: Icon(paused ? Icons.play_arrow : Icons.pause),
  );
}
