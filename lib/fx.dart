import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';
import 'util.dart';

/// Haptics + the little "juice" effects that make the app feel alive.
class Fx {
  static void tap() => HapticFeedback.selectionClick();
  static void light() => HapticFeedback.lightImpact();
  static void medium() => HapticFeedback.mediumImpact();
  static void heavy() => HapticFeedback.heavyImpact();

  /// Two quick buzzes: something good happened.
  static Future<void> win() async {
    HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 90));
    HapticFeedback.heavyImpact();
  }

  /// Two hard buzzes: careful, budget.
  static Future<void> warn() async {
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 120));
    HapticFeedback.heavyImpact();
  }

  /// Emoji rain across the whole screen.
  static void confetti(OverlayState overlay, List<String> emojis) {
    late OverlayEntry entry;
    entry = OverlayEntry(builder: (_) => _Confetti(emojis, () => entry.remove()));
    overlay.insert(entry);
  }
}

class _Confetti extends StatefulWidget {
  final List<String> emojis;
  final VoidCallback done;
  const _Confetti(this.emojis, this.done);
  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))
    ..forward().whenComplete(widget.done);
  final r = math.Random();
  late final List<List<double>> bits = List.generate(
      20, (i) => [r.nextDouble(), r.nextDouble() * .4, .6 + r.nextDouble() * .5, (r.nextDouble() - .5) * 8, r.nextInt(widget.emojis.length).toDouble()]);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (ctx, b) => AnimatedBuilder(
              animation: c,
              builder: (_, __) => Stack(children: [
                for (final q in bits)
                  Builder(builder: (_) {
                    final t = ((c.value - q[1]) / (1 - q[1])).clamp(0.0, 1.0);
                    return Positioned(
                      left: q[0] * (b.maxWidth - 30),
                      top: -40 + (b.maxHeight + 60) * t * q[2],
                      child: Opacity(
                        opacity: (1 - t * t).clamp(0.0, 1.0),
                        child: Transform.rotate(angle: q[3] * t, child: Text(widget.emojis[q[4].toInt()], style: const TextStyle(fontSize: 28))),
                      ),
                    );
                  }),
              ]),
            ),
          ),
        ),
      );
}

/// Pops in with a bouncy scale + fade. [delay] staggers siblings.
class PopIn extends StatefulWidget {
  final Widget child;
  final int delay;
  const PopIn({super.key, required this.child, this.delay = 0});
  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final int total = 380 + widget.delay;
  late final AnimationController c = AnimationController(vsync: this, duration: Duration(milliseconds: total));
  late final Animation<double> a = CurvedAnimation(parent: c, curve: Interval(widget.delay / total, 1, curve: Curves.easeOutBack));

  @override
  void initState() {
    super.initState();
    c.forward();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (_, child) => Opacity(opacity: a.value.clamp(0.0, 1.0), child: Transform.scale(scale: .88 + .12 * a.value, child: child)),
        child: widget.child,
      );
}

/// Numbers that roll up to their value (and re-roll whenever it changes).
class CountUp extends StatelessWidget {
  final double value;
  final TextStyle style;
  final String Function(double)? fmt;
  const CountUp({super.key, required this.value, required this.style, this.fmt});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text((fmt ?? money)(v), style: style),
      );
}

/// Progress bar that fills up when it appears.
class AnimBar extends StatelessWidget {
  final double pct;
  final Color color;
  const AnimBar(this.pct, this.color, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      height: 10,
      decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(6), border: Border.all(color: p.ink, width: 2)),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: pct.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => FractionallySizedBox(widthFactor: v, child: Container(color: color)),
      ),
    );
  }
}
