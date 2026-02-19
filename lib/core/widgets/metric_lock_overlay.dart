import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/metric_unlock_service.dart';

/// WHOOP-style progressiv metrika bloklovchi widget.
///
/// [daysCollected] joriy to'plangan kunlar soni.
/// [requiredDays] metrikani ochish uchun zarur kunlar.
/// [child] asosiy kontent (blur ostida ko'rinadi).
/// [metricName] ko'rsatiladigan metrika nomi.
///
/// Agar [daysCollected] >= [requiredDays] bo'lsa, child to'g'ridan-to'g'ri
/// ko'rsatiladi (hech qanday overlay yo'q).
class MetricLockOverlay extends StatelessWidget {
  final int daysCollected;
  final int requiredDays;
  final Widget child;
  final String metricName;
  final String? metricIcon;
  final BorderRadius? borderRadius;

  const MetricLockOverlay({
    super.key,
    required this.daysCollected,
    required this.requiredDays,
    required this.child,
    required this.metricName,
    this.metricIcon,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    // Ochiq bo'lsa to'g'ridan-to'g'ri ko'rsat
    if (MetricUnlockService.isUnlocked(daysCollected, requiredDays)) {
      return child;
    }

    final remaining = MetricUnlockService.daysRemaining(daysCollected, requiredDays);
    final prog = MetricUnlockService.progress(daysCollected, requiredDays);
    final radius = borderRadius ?? BorderRadius.circular(16);

    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          // ── Asosiy kontent (blur ostida) ──────────────────────────────────
          child,

          // ── Frosted glass blur overlay ────────────────────────────────────
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF000000).withOpacity(0.72),
                ),
              ),
            ),
          ),

          // ── Lock content ──────────────────────────────────────────────────
          Positioned.fill(
            child: _LockContent(
              metricName: metricName,
              metricIcon: metricIcon,
              daysCollected: daysCollected,
              requiredDays: requiredDays,
              remaining: remaining,
              progress: prog,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Lock ichidagi kontent
// ─────────────────────────────────────────────────────────────────────────────
class _LockContent extends StatelessWidget {
  final String metricName;
  final String? metricIcon;
  final int daysCollected;
  final int requiredDays;
  final int remaining;
  final double progress;

  const _LockContent({
    required this.metricName,
    required this.metricIcon,
    required this.daysCollected,
    required this.requiredDays,
    required this.remaining,
    required this.progress,
  });

  Color get _progressColor {
    if (progress < 0.33) return const Color(0xFFFF4444);
    if (progress < 0.66) return const Color(0xFFFFAA00);
    return const Color(0xFF00D47E);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Lock icon ring
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _progressColor.withOpacity(0.6), width: 1.5),
              color: _progressColor.withOpacity(0.12),
            ),
            child: Center(
              child: Text(
                metricIcon ?? '🔒',
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Metric name
          Text(
            metricName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),

          // Kalibrlanyapti subtitle
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _progressColor,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                'Kalibrlanyapti...',
                style: TextStyle(
                  color: _progressColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress bar
          SizedBox(
            width: 140,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Bar
                Container(
                  height: 4,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          colors: [
                            _progressColor.withOpacity(0.6),
                            _progressColor,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Days text
                Text(
                  '$daysCollected / $requiredDays kun',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // "X kun qoldi" badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            child: Text(
              '$remaining kun qoldi',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Mini versiya – kichik kartochkalar uchun (Recovery/Strain circle)
// ─────────────────────────────────────────────────────────────────────────────
class MetricLockMini extends StatelessWidget {
  final int daysCollected;
  final int requiredDays;
  final Widget child;
  final String metricName;
  final BorderRadius? borderRadius;

  const MetricLockMini({
    super.key,
    required this.daysCollected,
    required this.requiredDays,
    required this.child,
    required this.metricName,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    if (MetricUnlockService.isUnlocked(daysCollected, requiredDays)) {
      return child;
    }

    final remaining = MetricUnlockService.daysRemaining(daysCollected, requiredDays);
    final prog = MetricUnlockService.progress(daysCollected, requiredDays);
    final radius = borderRadius ?? BorderRadius.circular(12);

    Color progressColor;
    if (prog < 0.33) {
      progressColor = const Color(0xFFFF4444);
    } else if (prog < 0.66) {
      progressColor = const Color(0xFFFFAA00);
    } else {
      progressColor = const Color(0xFF00D47E);
    }

    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          child,
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(
                color: const Color(0xFF000000).withOpacity(0.78),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline_rounded, color: progressColor, size: 20),
                    const SizedBox(height: 4),
                    Text(
                      metricName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$remaining kun',
                      style: TextStyle(
                        color: progressColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Mini progress bar
                    SizedBox(
                      width: 50,
                      height: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: prog,
                          backgroundColor: Colors.white.withOpacity(0.1),
                          valueColor: AlwaysStoppedAnimation(progressColor),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
