import 'package:flutter/material.dart';
import '../services/metric_unlock_service.dart';

/// WHOOP-style metric wrapper.
///
/// Agar metrika hali ochilmagan bo'lsa:
///   - Child to'liq ko'rinadi (blur yo'q, lock yo'q)
///   - Bosiganda info bottom-sheet chiqadi
/// Agar ochilgan bo'lsa — child oddiy ko'rsatiladi.
class MetricLockOverlay extends StatelessWidget {
  final int daysCollected;
  final int requiredDays;
  final Widget child;
  final String metricName;
  final String? metricIcon;
  final String? metricDescription;
  final BorderRadius? borderRadius;

  const MetricLockOverlay({
    super.key,
    required this.daysCollected,
    required this.requiredDays,
    required this.child,
    required this.metricName,
    this.metricIcon,
    this.metricDescription,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    // Ochiq bo'lsa to'g'ridan-to'g'ri ko'rsat
    if (MetricUnlockService.isUnlocked(daysCollected, requiredDays)) {
      return child;
    }

    // Lock bo'lsa — child ko'rsatiladi, lekin tap ushlanadi
    return GestureDetector(
      onTap: () => _showInfoSheet(context),
      behavior: HitTestBehavior.opaque,
      child: child,
    );
  }

  void _showInfoSheet(BuildContext context) {
    final remaining = MetricUnlockService.daysRemaining(daysCollected, requiredDays);
    final prog = MetricUnlockService.progress(daysCollected, requiredDays);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _MetricInfoSheet(
        metricName: metricName,
        metricIcon: metricIcon ?? '📊',
        metricDescription: metricDescription,
        daysCollected: daysCollected,
        requiredDays: requiredDays,
        remaining: remaining,
        progress: prog,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Mini versiya – kichik kartochkalar uchun (Recovery/Strain/Sleep circle)
// ─────────────────────────────────────────────────────────────────────────────
class MetricLockMini extends StatelessWidget {
  final int daysCollected;
  final int requiredDays;
  final Widget child;
  final String metricName;
  final String? metricDescription;
  final BorderRadius? borderRadius;

  const MetricLockMini({
    super.key,
    required this.daysCollected,
    required this.requiredDays,
    required this.child,
    required this.metricName,
    this.metricDescription,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    // Ochiq — oddiy ko'rsat
    if (MetricUnlockService.isUnlocked(daysCollected, requiredDays)) {
      return child;
    }

    // Lock — child ko'rinadi, bosiganda info chiqadi
    return GestureDetector(
      onTap: () => _showInfoSheet(context),
      behavior: HitTestBehavior.opaque,
      child: child,
    );
  }

  void _showInfoSheet(BuildContext context) {
    final remaining = MetricUnlockService.daysRemaining(daysCollected, requiredDays);
    final prog = MetricUnlockService.progress(daysCollected, requiredDays);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _MetricInfoSheet(
        metricName: metricName,
        metricIcon: '📊',
        metricDescription: metricDescription,
        daysCollected: daysCollected,
        requiredDays: requiredDays,
        remaining: remaining,
        progress: prog,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Info Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
class _MetricInfoSheet extends StatelessWidget {
  final String metricName;
  final String metricIcon;
  final String? metricDescription;
  final int daysCollected;
  final int requiredDays;
  final int remaining;
  final double progress;

  const _MetricInfoSheet({
    required this.metricName,
    required this.metricIcon,
    required this.daysCollected,
    required this.requiredDays,
    required this.remaining,
    required this.progress,
    this.metricDescription,
  });

  Color get _progressColor {
    if (progress < 0.33) return const Color(0xFFFF4444);
    if (progress < 0.66) return const Color(0xFFFFAA00);
    return const Color(0xFF00D47E);
  }

  @override
  Widget build(BuildContext context) {
    final isAlmostUnlocked = remaining <= 1;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1923),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _progressColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Icon + Title row
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _progressColor.withOpacity(0.15),
                  border: Border.all(
                    color: _progressColor.withOpacity(0.4),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(metricIcon, style: const TextStyle(fontSize: 24)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metricName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAlmostUnlocked
                          ? 'Ertaga ochiladi!'
                          : '$remaining kun qoldi',
                      style: TextStyle(
                        fontSize: 13,
                        color: _progressColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Description
          if (metricDescription != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                metricDescription!,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade400,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Progress section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ma\'lumot to\'planishi',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                '$daysCollected / $requiredDays kun',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade400,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withOpacity(0.08),
              valueColor: AlwaysStoppedAnimation(_progressColor),
            ),
          ),

          const SizedBox(height: 20),

          // Info text
          Row(
            children: [
              Icon(
                isAlmostUnlocked
                    ? Icons.check_circle_outline
                    : Icons.info_outline,
                color: _progressColor,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAlmostUnlocked
                      ? 'WHOOP qurilmangizni kiyib turing — ertaga to\'liq ma\'lumot tayyor bo\'ladi!'
                      : 'WHOOP qurilmangizni $remaining kun kiyib yuring. $metricName avtomatik ravishda ochiladi.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
