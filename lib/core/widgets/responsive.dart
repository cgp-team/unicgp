import 'dart:math' as math;

import 'package:flutter/material.dart';

abstract final class AppBreakpoints {
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1000;

  static EdgeInsets contentPadding(
    BuildContext context, {
    double maxWidth = 840,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = math.max(20.0, (width - maxWidth) / 2 + 20);
    return EdgeInsets.symmetric(horizontal: horizontal, vertical: 20);
  }
}

class ContentContainer extends StatelessWidget {
  const ContentContainer({
    super.key,
    required this.child,
    this.maxWidth = 1120,
    this.fill = false,
  });

  final Widget child;
  final double maxWidth;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      widthFactor: fill ? 1 : null,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
