
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

class StatusDot extends StatelessWidget {
  const StatusDot(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: status == 'idle' ? Colors.transparent : AppColors.status(status),
      border: Border.all(color: AppColors.status(status)),
    ),
  );
}
