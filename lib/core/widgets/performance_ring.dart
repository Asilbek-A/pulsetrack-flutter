import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Reusable Performance Ring Widget - used in Sleep, Recovery, and Strain screens
class PerformanceRing extends StatelessWidget {
  final int score;
  final String label;
  final Color? progressColor;
  final String? subtitle;
  final VoidCallback? onTap;

  const PerformanceRing({
    super.key,
    required this.score,
    required this.label,
    this.progressColor,
    this.subtitle,
    this.onTap,
  });

  Color _getProgressColor() {
    if (progressColor != null) return progressColor!;
    if (score >= 70) return const Color(0xFF00D47E);
    if (score >= 40) return const Color(0xFFFFC857);
    return const Color(0xFFFF4B5C);
  }

  @override
  Widget build(BuildContext context) {
    final ring = Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: SizedBox(
          width: 200,
          height: 200,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Background circle (to'liq doira)
              CustomPaint(
                painter: _FullCirclePainter(
                  progress: score / 100,
                  bgColor: const Color(0xFF1C2129),
                  progressColor: _getProgressColor(),
                  strokeWidth: 8,
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'WHOOP',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        letterSpacing: 6,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 4),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '$score',
                            style: const TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.w300,
                              color: Colors.white,
                              height: 1,
                            ),
                          ),
                          const TextSpan(
                            text: '%',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w300,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.grey,
                        letterSpacing: 2,
                        height: 1.3,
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
                          letterSpacing: 0.5,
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

// Full circle painter - WHOOP style
class _FullCirclePainter extends CustomPainter {
  final double progress;
  final Color bgColor;
  final Color progressColor;
  final double strokeWidth;

  _FullCirclePainter({
    required this.progress,
    required this.bgColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth;
    
    // Background - to'liq doira
    final bgPaint = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress - yuqoridan boshlab soat yo'nalishida
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // -90 gradus (yuqori) dan boshlab, progress * 360 gradus
    const startAngle = -math.pi / 2; // Yuqoridan boshlash
    final sweepAngle = 2 * math.pi * progress; // To'liq doira uchun 2*pi

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

