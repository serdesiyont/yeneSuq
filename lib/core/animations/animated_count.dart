import 'package:flutter/material.dart';
import '../utils/money.dart';
import 'motion.dart';

class AnimatedCount extends StatelessWidget {
  final num value;
  final bool money;
  final TextStyle? style;

  const AnimatedCount({
    super.key,
    required this.value,
    this.money = false,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: Motion.slow,
      curve: Motion.curve,
      builder: (_, v, __) => Text(
        money ? Money.format(v) : v.toStringAsFixed(0),
        style: style,
      ),
    );
  }
}
