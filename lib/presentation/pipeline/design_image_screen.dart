import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

/// One screen of a blueprint's design, to zoom into.
@RoutePage()
class DesignImageScreen extends StatelessWidget {
  const DesignImageScreen({
    super.key,
    required this.title,
    required this.bytes,
  });
  final String title;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: InteractiveViewer(
      maxScale: 5,
      child: Center(child: Image.memory(bytes)),
    ),
  );
}
