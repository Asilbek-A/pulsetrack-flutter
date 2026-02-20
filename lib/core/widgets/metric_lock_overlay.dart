import 'package:flutter/material.dart';
import '../services/metric_unlock_service.dart';

/// WHOOP-style metric wrapper.
///
/// If the metric is not yet unlocked:
///   - Child is shown normally (no blur, no lock icon)
///   - Tapping shows an info bottom-sheet
/// If unlocked — child is shown as-is.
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
    if (MetricUnlockService.isUnlocked(daysCollected, requiredDays)) {
      return child;
    }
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
// Mini version – for small cards (Recovery / Strain / Sleep circles)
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
    if (MetricUnlockService.isUnlocked(daysCollected, requiredDays)) {
      return child;
    }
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
                          ? 'Unlocks tomorrow!'
                          : '$remaining ${remaining == 1 ? 'day' : 'days'} remaining',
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
                'DATA COLLECTED',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$daysCollected / $requiredDays days',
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
                      ? 'Keep wearing your WHOOP — $metricName will be ready tomorrow!'
                      : 'Keep wearing your WHOOP for $remaining more ${remaining == 1 ? 'day' : 'days'}. $metricName will unlock automatically.',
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
