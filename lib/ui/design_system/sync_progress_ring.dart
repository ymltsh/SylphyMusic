import 'package:flutter/material.dart';

/// Compact replacement for the shell's global busy indicator.
class SyncProgressRing extends StatelessWidget {
  const SyncProgressRing({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(strokeWidth: 2.5, semanticsLabel: '正在同步'),
  );
}
