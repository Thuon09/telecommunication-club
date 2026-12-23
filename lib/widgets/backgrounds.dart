import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Faint technical grid used behind dark hero sections.
class GridPainter extends CustomPainter {
  const GridPainter({
    this.color = const Color(0x14FFFFFF),
    this.spacing = 48,
    this.dotColor,
  });

  final Color color;
  final double spacing;
  final Color? dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 1;

    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    if (dotColor != null) {
      final dot = Paint()..color = dotColor!;
      for (double x = 0; x <= size.width; x += spacing) {
        for (double y = 0; y <= size.height; y += spacing) {
          canvas.drawCircle(Offset(x, y), 1.1, dot);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant GridPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.spacing != spacing ||
      oldDelegate.dotColor != dotColor;
}

/// Concentric radio rings that slowly rotate, used as hero decoration.
class SignalRings extends StatefulWidget {
  const SignalRings({
    super.key,
    this.size = 520,
    this.color = AppColors.accent,
    this.animate = true,
  });

  final double size;
  final Color color;
  final bool animate;

  @override
  State<SignalRings> createState() => _SignalRingsState();
}

class _SignalRingsState extends State<SignalRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
    if (widget.animate) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _SignalRingsPainter(
              progress: _controller.value,
              color: widget.color,
            ),
          );
        },
      ),
    );
  }
}

class _SignalRingsPainter extends CustomPainter {
  _SignalRingsPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (var i = 1; i <= 5; i++) {
      final radius = maxRadius * i / 5;
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.035 + i * 0.012);
      canvas.drawCircle(center, radius, ringPaint);
    }

    for (var i = 1; i <= 3; i++) {
      final radius = maxRadius * (0.28 + i * 0.18);
      final rotation = progress * math.pi * 2 * (i.isEven ? 1 : -1) * 0.6;
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: rotation,
          endAngle: rotation + math.pi * 0.9,
          colors: [
            color.withValues(alpha: 0.0),
            color.withValues(alpha: 0.45),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: center, radius: radius),
        );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        rotation,
        math.pi * 0.9,
        false,
        arcPaint,
      );

      final dotAngle = rotation + math.pi * 0.45;
      final dot = Offset(
        center.dx + radius * math.cos(dotAngle),
        center.dy + radius * math.sin(dotAngle),
      );
      canvas.drawCircle(
        dot,
        3.2,
        Paint()..color = color.withValues(alpha: 0.75),
      );
      canvas.drawCircle(
        dot,
        8,
        Paint()..color = color.withValues(alpha: 0.12),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SignalRingsPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Soft radial glow blob.
class GlowOrb extends StatelessWidget {
  const GlowOrb({
    super.key,
    required this.size,
    this.color = AppColors.accent,
    this.opacity = 0.28,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Decorative dotted pattern for light sections.
class DottedBackdrop extends StatelessWidget {
  const DottedBackdrop({super.key, this.color = AppColors.border});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DotPainter(color: color),
      size: Size.infinite,
    );
  }
}

class _DotPainter extends CustomPainter {
  const _DotPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.55);
    const gap = 26.0;
    for (double x = 0; x <= size.width; x += gap) {
      for (double y = 0; y <= size.height; y += gap) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotPainter oldDelegate) =>
      oldDelegate.color != color;
}
