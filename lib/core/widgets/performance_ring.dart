import 'package:flutter/material.dart';
import 'dart:math' as math;

/// WHOOP-style Performance Ring Widget
/// Used in Recovery, Strain, and Sleep detail screens.
/// Features:
///  - Full 360° arc from top-center
///  - Thick track with rounded caps
///  - Score inside with label & subtitle
///  - Glow effect on the progress arc
class PerformanceRing extends StatelessWidget {
  final int score;
  final String label;
  final Color? progressColor;
  final String? subtitle;
  final VoidCallback? onTap;
  final double maxValue;
  final bool showPercentSign;

  const PerformanceRing({
    super.key,
    required this.score,
    required this.label,
    this.progressColor,
    this.subtitle,
    this.onTap,
    this.maxValue = 100,
    this.showPercentSign = true,
  });

  Color _getProgressColor() {
    if (progressColor != null) return progressColor!;
    if (score >= 67) return const Color(0xFF00D47E);
    if (score >= 34) return const Color(0xFFFFC857);
    return const Color(0xFFFF4B5C);
  }

  @override
  Widget build(BuildContext context) {
    final color = _getProgressColor();
    final ring = Container(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: SizedBox(
          width: 210,
          height: 210,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Glow behind the ring
              CustomPaint(
                painter: _RingGlowPainter(
                  progress: (score / maxValue).clamp(0.0, 1.0),
                  color: color,
                  strokeWidth: 10,
                ),
              ),
              // Main ring
              CustomPaint(
                painter: _WhoopRingPainter(
                  progress: (score / maxValue).clamp(0.0, 1.0),
                  bgColor: const Color(0xFF1A1A1A),
                  progressColor: color,
                  strokeWidth: 10,
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Score
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '$score',
                            style: const TextStyle(
                              fontSize: 54,
                              fontWeight: FontWeight.w200,
                              color: Colors.white,
                              height: 1,
                              letterSpacing: -2,
                            ),
                          ),
                          if (showPercentSign)
                            const TextSpan(
                              text: '%',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w200,
                                color: Colors.white70,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Label
                    Text(
                      label.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: ring);
    }
    return ring;
  }
}

/// WHOOP-style ring painter with rounded stroke caps
class _WhoopRingPainter extends CustomPainter {
  final double progress;
  final Color bgColor;
  final Color progressColor;
  final double strokeWidth;

  _WhoopRingPainter({
    required this.progress,
    required this.bgColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth;

    // Background track
    final bgPaint = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    if (progress <= 0) return;

    // Progress arc — start from top (-90°)
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _WhoopRingPainter old) =>
      old.progress != progress || old.progressColor != progressColor;
}

/// Subtle glow behind the progress arc
class _RingGlowPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _RingGlowPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth;

    final glowPaint = Paint()
      ..color = color.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 12
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingGlowPainter old) =>
      old.progress != progress || old.color != color;
}