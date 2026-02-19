import 'package:flutter/material.dart';

/// Battery-style calorie widget
class BatteryCalorieWidget extends StatelessWidget {
  final double currentCalories;
  final double goalCalories;
  final double? remainingCalories;
  final Color? color;

  const BatteryCalorieWidget({
    super.key,
    required this.currentCalories,
    required this.goalCalories,
    this.remainingCalories,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (currentCalories / goalCalories).clamp(0.0, 1.0);
    final remaining = remainingCalories ?? (goalCalories - currentCalories).clamp(0.0, double.infinity);
    final batteryColor = color ?? _getBatteryColor(progress);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'YOQILGAN KALORIYA',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  color: Colors.grey,
                ),
              ),
              Text(
                '${currentCalories.toStringAsFixed(0)} / ${goalCalories.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Battery shape
          Stack(
            children: [
              // Battery body
              Container(
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade700, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    children: [
                      // Filled portion
                      FractionallySizedBox(
                        widthFactor: progress,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                batteryColor,
                                batteryColor.withOpacity(0.8),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Percentage text
                      Center(
                        child: Text(
                          '${(progress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Battery terminal (top)
              Positioned(
                top: -4,
                right: 20,
                child: Container(
                  width: 20,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Maqsadga: ${remaining.toStringAsFixed(0)} kcal qoldi',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade400,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: batteryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getStatusText(progress),
                  style: TextStyle(
                    fontSize: 11,
                    color: batteryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getBatteryColor(double progress) {
    if (progress >= 1.0) return const Color(0xFF00D47E); // Full - Green
    if (progress >= 0.75) return const Color(0xFF00E0FF); // High - Cyan
    if (progress >= 0.50) return const Color(0xFFFFC857); // Medium - Yellow
    if (progress >= 0.25) return const Color(0xFFFF9800); // Low - Orange
    return const Color(0xFFFF4B5C); // Very Low - Red
  }

  String _getStatusText(double progress) {
    if (progress >= 1.0) return 'TO\'LDIRILGAN';
    if (progress >= 0.75) return 'YUQORI';
    if (progress >= 0.50) return 'O\'RTACHA';
    if (progress >= 0.25) return 'PAST';
    return 'JUDAM PAST';
  }
}

