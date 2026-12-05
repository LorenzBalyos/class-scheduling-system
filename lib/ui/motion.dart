import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'common.dart';

// ─────────────────────────────────────────────────────────────────────────
// Motion toolkit: the animations that give the app its own personality.
// ─────────────────────────────────────────────────────────────────────────

/// Soft coral and blush bubbles drifting slowly behind everything.
class BubbleBackground extends StatefulWidget {
  const BubbleBackground({super.key, required this.child});
  final Widget child;

  @override
  State<BubbleBackground> createState() => _BubbleBackgroundState();
}

class _BubbleBackgroundState extends State<BubbleBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  )..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.charcoal),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _t,
            builder: (_, _) => CustomPaint(painter: _BubblePainter(_t.value)),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter(this.t);
  final double t;

  // (x, y, radius, speed, phase, color) as fractions of the screen.
  static const _bubbles = [
    (0.12, 0.18, 0.22, 1.0, 0.0, AppColors.coral),
    (0.82, 0.12, 0.16, 1.3, 1.7, AppColors.blush),
    (0.70, 0.78, 0.26, 0.8, 3.1, AppColors.coral),
    (0.30, 0.86, 0.14, 1.6, 4.4, AppColors.blush),
    (0.55, 0.40, 0.10, 2.0, 2.2, AppColors.coral),
    (0.95, 0.52, 0.12, 1.2, 5.3, AppColors.blush),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.max(size.width, size.height);
    for (final (x, y, r, speed, phase, color) in _bubbles) {
      final a = t * math.pi * 2 * speed + phase;
      final c = Offset(
        size.width * x + math.cos(a) * s * 0.04,
        size.height * y + math.sin(a * 0.8) * s * 0.05,
      );
      final radius = s * r * (1 + math.sin(a * 0.6) * 0.06);
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(c, radius, [
            color.withValues(alpha: 0.13),
            color.withValues(alpha: 0),
          ]),
      );
    }
    // Faint dot grid, like graph paper.
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.035);
    for (var x = 18.0; x < size.width; x += 28) {
      for (var y = 18.0; y < size.height; y += 28) {
        canvas.drawCircle(Offset(x, y), 1, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.t != t;
}

/// Pops a widget in (fade + rise + gentle overshoot), after [delay].
/// Give siblings increasing delays for a staggered cascade.
class PopIn extends StatefulWidget {
  const PopIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.from = const Offset(0, 24),
  });

  final Widget child;
  final Duration delay;
  final Offset from;

  /// Delay for the n-th item of a list (capped so long lists stay snappy).
  static Duration stagger(int i, {int stepMs = 55, int max = 10}) =>
      Duration(milliseconds: stepMs * math.min(i, max));

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final fade = Curves.easeOut.transform(_c.value);
        final move = Curves.easeOutBack.transform(_c.value);
        return Opacity(
          opacity: fade,
          child: Transform.translate(
            offset: widget.from * (1 - move),
            child: Transform.scale(scale: 0.94 + 0.06 * move, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Lifts and glows on hover, squishes slightly when pressed.
class HoverLift extends StatefulWidget {
  const HoverLift({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 28,
    this.glow,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Color? glow;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final glow = widget.glow ?? AppColors.coral;
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _down = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null
            ? null
            : (_) => setState(() => _down = true),
        onTapUp: widget.onTap == null
            ? null
            : (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 140),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, _hover ? -4 : 0, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: [
                BoxShadow(
                  color: glow.withValues(alpha: _hover ? 0.28 : 0),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// A number that counts up to its value.
class CountUp extends StatelessWidget {
  const CountUp(this.value, {super.key, required this.style});
  final num value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('${v.round()}', style: style),
    );
  }
}

/// Concentric rings that ripple outward — the app's logo mark.
class PulseRings extends StatefulWidget {
  const PulseRings({super.key, this.size = 44, this.color = AppColors.coral});
  final double size;
  final Color color;

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) =>
            CustomPaint(painter: _RingsPainter(_c.value, widget.color)),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    // Three rings, each growing and fading, offset in time.
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(
        c,
        r * (0.32 + 0.66 * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.07
          ..color = color.withValues(alpha: (1 - p) * 0.9),
      );
    }
    canvas.drawCircle(
      c,
      r * 0.24,
      Paint()
        ..shader = ui.Gradient.linear(
          c - Offset(r * 0.24, r * 0.24),
          c + Offset(r * 0.24, r * 0.24),
          const [AppColors.blush, AppColors.coral],
        ),
    );
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t || old.color != color;
}

/// Gently beating scale, used on conflict warnings.
class Heartbeat extends StatefulWidget {
  const Heartbeat({super.key, required this.child, this.active = true});
  final Widget child;
  final bool active;

  @override
  State<Heartbeat> createState() => _HeartbeatState();
}

class _HeartbeatState extends State<Heartbeat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        // Two quick beats, then a rest: "ba-dum … ba-dum".
        final t = _c.value;
        final beat = t < 0.14
            ? math.sin(t / 0.14 * math.pi)
            : t < 0.32
            ? 0.6 * math.sin((t - 0.18) / 0.14 * math.pi).clamp(0, 1)
            : 0.0;
        return Transform.scale(scale: 1 + 0.12 * beat, child: child);
      },
      child: widget.child,
    );
  }
}

/// Page change: the new page is revealed through a growing circle,
/// like a bubble expanding from the top-left corner.
Widget circleRevealTransition(Widget child, Animation<double> animation) {
  return AnimatedBuilder(
    animation: animation,
    builder: (_, c) {
      final t = Curves.easeInOutCubic.transform(animation.value);
      return ClipPath(
        clipper: _CircleClipper(t),
        child: Opacity(opacity: 0.35 + 0.65 * t, child: c),
      );
    },
    child: child,
  );
}

class _CircleClipper extends CustomClipper<Path> {
  _CircleClipper(this.t);
  final double t;

  @override
  Path getClip(Size size) {
    final radius =
        math.sqrt(size.width * size.width + size.height * size.height) * t;
    return Path()..addOval(
      Rect.fromCircle(center: const Offset(0, 0), radius: radius + 1),
    );
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.t != t;
}

/// Shows a dialog that bounces in over a blurred background.
Future<T?> showBubbleDialog<T>(BuildContext context, WidgetBuilder builder) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, a, _, child) {
      final pop = CurvedAnimation(
        parent: a,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 6 * a.value, sigmaY: 6 * a.value),
        child: FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween(begin: 0.85, end: 1.0).animate(pop),
            child: child,
          ),
        ),
      );
    },
  );
}
