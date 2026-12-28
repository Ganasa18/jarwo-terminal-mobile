
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/agent_profile.dart';

class AgentBadge extends StatelessWidget {
  const AgentBadge({super.key, this.profile, required this.id, this.size = 24});
  final AgentProfile? profile;
  final String id;
  final double size;
  @override
  Widget build(BuildContext context) {
    final hex = profile?.color.replaceFirst('#', '');
    final color = Color(
      hex == null
          ? 0xff899cac
          : int.tryParse('ff$hex', radix: 16) ?? 0xff899cac,
    );
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        profile?.short ?? id.substring(0, id.length.clamp(0, 2)).toUpperCase(),
        style: TextStyle(
          fontFamily: 'monospace',
          fontWeight: FontWeight.w700,
          fontSize: size * .4,
          color: color.computeLuminance() > .5 ? Colors.black : Colors.white,
        ),
      ),
    );
  }
}
