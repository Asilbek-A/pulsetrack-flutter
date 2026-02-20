import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/models/health_data.dart';
import '../../../core/models/device_capabilities.dart';
import '../../../core/widgets/metric_lock_overlay.dart';
import '../../../core/services/metric_unlock_service.dart';

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthDataProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF000000),
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                // Header
                SliverToBoxAdapter(
                  child: _Header(isConnected: provider.isConnected),
                ),
                
                // Calibration Progress Banner (agar hali to'liq kalibrlanmagan bo'lsa)
                if (provider.daysOfData < MetricUnlockService.kBiologicalAgeDays)
                  SliverToBoxAdapter(
                    child: _CalibrationBanner(daysCollected: provider.daysOfData),
                  ),

                // Heart Rate Section (Large)
                SliverToBoxAdapter(
                  child: _HeartRateSection(provider: provider),
                ),
                
                // Other Metrics Grid
                SliverToBoxAdapter(
                  child: _MetricsGridSection(provider: provider),
                ),
                
                // Daily Stats Section
                SliverToBoxAdapter(
                  child: _DailyStatsSection(provider: provider),
                ),
                
                // Activity Section
                SliverToBoxAdapter(
                  child: _ActivitySection(provider: provider),
                ),
                
                // Heart Rate Zones
                SliverToBoxAdapter(
                  child: _HRZonesSection(provider: provider),
                ),
                
                // Health Trends
                SliverToBoxAdapter(
                  child: _HealthTrendsSection(provider: provider),
                ),
                
                const SliverToBoxAdapter(
                  child: SizedBox(height: 100),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============== CALIBRATION BANNER ==============
/// WHOOP-style kalibrlash jarayoni banneri.
/// Foydalanuvchi har bir metrika uchun qancha days qolganini ko'radi.
class _CalibrationBanner extends StatelessWidget {
  final int daysCollected;
  const _CalibrationBanner({required this.daysCollected});

  @override
  Widget build(BuildContext context) {
    // Next ochilish nima?
    final milestones = [
      (days: MetricUnlockService.kSleepDays, label: 'Sleep & Recovery'),
      (days: MetricUnlockService.kSleepCoachDays, label: 'Sleep Coach'),
      (days: MetricUnlockService.kHealthMonitorDays, label: 'Health Monitor'),
      (days: MetricUnlockService.kBiologicalAgeDays, label: 'Biological Age'),
    ];

    final next = milestones.where((m) => daysCollected < m.days).firstOrNull;
    if (next == null) return const SizedBox.shrink();

    final remaining = next.days - daysCollected;
    final progress = daysCollected / next.days;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF10141A),
            const Color(0xFF000000).withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF00E0FF).withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          // Circular progress indicator
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  strokeWidth: 3,
                  backgroundColor: Colors.white.withOpacity(0.08),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF00E0FF)),
                ),
                Text(
                  '$daysCollected',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${next.label} ochilishiga $remaining days remaining',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  MetricUnlockService.calibrationPhase(daysCollected),
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          // Pulse animation dot
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF00E0FF),
            ),
          ),
        ],
      ),
    );
  }
}

// ============== HEADER ==============
class _Header extends StatelessWidget {
  final bool isConnected;
  const _Header({required this.isConnected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HEALTH MONITOR',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 2,
                  color: Colors.grey,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Real-time Vitals',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isConnected 
                  ? Colors.green.withOpacity(0.2) 
                  : Colors.red.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isConnected ? Colors.green : Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isConnected ? 'Connected' : 'Offline',
                  style: TextStyle(
                    fontSize: 12,
                    color: isConnected ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============== HEART RATE SECTION (Large) ==============
class _HeartRateSection extends StatelessWidget {
  final HealthDataProvider provider;
  const _HeartRateSection({required this.provider});

  @override
  Widget build(BuildContext context) {
    final currentHR = provider.currentHR;
    final hrHistory = provider.hrHistory;
    
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.favorite_rounded, color: Color(0xFFEF4444), size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HEART RATE',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          currentHR > 0 ? '$currentHR' : '--',
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            'BPM',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Zone O',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hrHistory.isNotEmpty) ...[
            const SizedBox(height: 20),
            SizedBox(
              height: 100,
              child: _buildHRChart(hrHistory),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHRChart(List<dynamic> hrHistory) {
    if (hrHistory.isEmpty) return const SizedBox();
    
    // Get last 20 readings for chart
    final recent = hrHistory.length > 20 
        ? hrHistory.sublist(hrHistory.length - 20)
        : hrHistory;
    
    // Normalize HR values to double to avoid int/double type issues
    final hrValues = recent
        .map<double>((r) => (r.bpm as num).toDouble())
        .toList(growable: false);

    double maxHR = hrValues.reduce((a, b) => a > b ? a : b);
    double minHR = hrValues.reduce((a, b) => a < b ? a : b);

    // Add some padding to chart range
    double maxValue = maxHR + 10.0;
    double minValue = (minHR - 10.0).clamp(0.0, 200.0);

    // Ensure we always have a non-zero range
    if (maxValue <= minValue) {
      maxValue = minValue + 1.0;
    }
    
    return CustomPaint(
      painter: _HRChartPainter(
        data: hrValues,
        maxValue: maxValue,
        minValue: minValue,
      ),
    );
  }
}

class _HRChartPainter extends CustomPainter {
  final List<double> data;
  final double maxValue;
  final double minValue;

  _HRChartPainter({
    required this.data,
    required this.maxValue,
    required this.minValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = const Color(0xFFEF4444)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final stepX = data.length > 1 ? size.width / (data.length - 1) : 0.0;
    final rawRange = maxValue - minValue;
    final range = rawRange == 0 ? 1.0 : rawRange;

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final normalized = (data[i] - minValue) / range;
      final y = size.height - (normalized * size.height);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);

    // Draw current point
    if (data.isNotEmpty) {
      final lastX = (data.length - 1) * stepX;
      final lastY = size.height - ((data.last - minValue) / range * size.height);
      
      canvas.drawCircle(
        Offset(lastX, lastY),
        4,
        Paint()..color = Colors.white,
      );
      
      // Draw vertical dashed line
      final dashPaint = Paint()
        ..color = Colors.white.withOpacity(0.3)
        ..strokeWidth = 1;
      
      final dashPath = Path();
      for (double y = 0; y < size.height; y += 4) {
        dashPath.moveTo(lastX, y);
        dashPath.lineTo(lastX, (y + 2).clamp(0.0, size.height));
      }
      canvas.drawPath(dashPath, dashPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============== METRICS GRID SECTION ==============
class _MetricsGridSection extends StatelessWidget {
  final HealthDataProvider provider;
  const _MetricsGridSection({required this.provider});

  /// Metrika kartochkasini lock overlay bilan o'rab qaytaradi
  Widget _locked({
    required Widget card,
    required int requiredDays,
    required String metricName,
    required String metricIcon,
  }) {
    return MetricLockMini(
      daysCollected: provider.daysOfData,
      requiredDays: requiredDays,
      metricName: metricName,
      child: card,
    );
  }

  @override
  Widget build(BuildContext context) {
    final caps = provider.capabilities;
    final days = provider.daysOfData;
    final cardWidth = (MediaQuery.of(context).size.width - 48) / 2;

    // Build metrics grid – har doim barcha metrikalarni ko'rsatamiz
    List<Widget> metricCards = [];

    // ── Respiratory Rate (3+ kun) ────────────────────────────────────────────
    if (caps.hasRespiratoryRate || days < MetricUnlockService.kRespiratoryRateDays) {
      final resp = provider.currentRespiratoryRate;
      final respValue = resp != null ? resp.toStringAsFixed(1) : '--';
      final status = resp != null
          ? (resp < 13.8 ? 'low < 13.8' : (resp <= 20 ? 'normal' : 'high'))
          : '-- rpm';
      metricCards.add(SizedBox(
        width: cardWidth,
        child: _locked(
          requiredDays: MetricUnlockService.kRespiratoryRateDays,
          metricName: 'Respiratory Rate',
          metricIcon: '🌬️',
          card: _HealthMetricCard(
            icon: Icons.air_rounded,
            iconColor: const Color(0xFF10B981),
            title: 'Respiratory Rate',
            value: respValue,
            unit: 'rpm',
            status: status,
            statusColor: Colors.green,
          ),
        ),
      ));
    }

    // ── SpO2 (30+ kun) ───────────────────────────────────────────────────────
    if (caps.hasSpO2 || days < MetricUnlockService.kSpO2Days) {
      final spo2 = provider.currentSpO2;
      final spo2Value = spo2 != null ? '$spo2' : '--';
      final status = spo2 != null
          ? (spo2 >= 95 && spo2 <= 100 ? 'within 95% - 100%' : 'low')
          : '-- %';
      metricCards.add(SizedBox(
        width: cardWidth,
        child: _locked(
          requiredDays: MetricUnlockService.kSpO2Days,
          metricName: 'SpO₂',
          metricIcon: '💧',
          card: _HealthMetricCard(
            icon: Icons.water_drop_rounded,
            iconColor: const Color(0xFFEF4444),
            title: 'Blood Oxygen (SpO₂)',
            value: spo2Value,
            unit: '%',
            status: status,
            statusColor: spo2 != null && spo2 >= 95 ? Colors.green : Colors.orange,
          ),
        ),
      ));
    }

    // ── RHR (3+ kun) ─────────────────────────────────────────────────────────
    if (caps.hasHeartRate) {
      final rhr = provider.userProfilee.restingHR;
      final status = rhr >= 56 && rhr <= 61 ? 'within 56 - 61' : 'outside range';
      metricCards.add(SizedBox(
        width: cardWidth,
        child: _locked(
          requiredDays: MetricUnlockService.kRHRDays,
          metricName: 'RHR',
          metricIcon: '❤️',
          card: _HealthMetricCard(
            icon: Icons.favorite_rounded,
            iconColor: const Color(0xFF22D3EE),
            title: 'RHR',
            value: '$rhr',
            unit: 'bpm',
            status: status,
            statusColor: Colors.green,
          ),
        ),
      ));
    }

    // ── HRV Score (3+ kun) ───────────────────────────────────────────────────
    if (caps.hasHRV || days < MetricUnlockService.kHRVDays) {
      final hasHRV = provider.currentHRV != null;
      final hrvScore = hasHRV ? provider.hrvScore : 0.0;
      final status = hasHRV
          ? ((hrvScore >= 60 && hrvScore <= 80) ? 'near optimal' : (hrvScore > 80 ? 'high' : 'low'))
          : '-- score';
      metricCards.add(SizedBox(
        width: cardWidth,
        child: _locked(
          requiredDays: MetricUnlockService.kHRVDays,
          metricName: 'HRV',
          metricIcon: '📈',
          card: _HealthMetricCard(
            icon: Icons.show_chart_rounded,
            iconColor: const Color(0xFFF59E0B),
            title: 'HRV SCORE',
            value: hasHRV ? hrvScore.toStringAsFixed(0) : '--',
            unit: '',
            status: status,
            statusColor: Colors.green,
          ),
        ),
      ));
    }

    // ── Skin Temperature (30+ kun) ───────────────────────────────────────────
    if (caps.hasTemperature || days < MetricUnlockService.kTemperatureDays) {
      final rawTemp = provider.currentTemperature;
      final temp = rawTemp != null ? rawTemp - 36.5 : null;
      final tempValue = temp != null
          ? (temp >= 0 ? '+${temp.toStringAsFixed(1)}' : temp.toStringAsFixed(1))
          : '--';
      final status = temp != null
          ? (temp >= -0.4 && temp <= 0.6 ? 'within -0.4 to +0.6' : 'outside range')
          : '-- °C';
      metricCards.add(SizedBox(
        width: cardWidth,
        child: _locked(
          requiredDays: MetricUnlockService.kTemperatureDays,
          metricName: 'Temperature',
          metricIcon: '🌡️',
          card: _HealthMetricCard(
            icon: Icons.thermostat_rounded,
            iconColor: const Color(0xFFF97316),
            title: 'Skin Temp (from Baseline)',
            value: tempValue,
            unit: '°C',
            status: status,
            statusColor: Colors.green,
          ),
        ),
      ));
    }

    if (metricCards.isEmpty) {
      return Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        child: const Center(
          child: Text(
            'No data available',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: metricCards,
      ),
    );
  }
}

class _HealthMetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String unit;
  final String status;
  final Color statusColor;

  const _HealthMetricCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.unit,
    required this.status,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 48) / 2,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF000000),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A1A1A), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: iconColor.withOpacity(0.12),
                  ),
                  child: Icon(icon, color: iconColor, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w300,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: statusColor,
                  size: 13,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 10,
                      color: statusColor,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============== DAILY STATS ==============
class _DailyStatsSection extends StatelessWidget {
  final HealthDataProvider provider;
  const _DailyStatsSection({required this.provider});

  @override
  Widget build(BuildContext context) {
    final caps = provider.capabilities;
    List<Widget> statWidgets = [];
    
    // Steps (if available)
    if (caps.hasSteps) {
      statWidgets.add(_ProgressStat(
        icon: Icons.directions_walk_rounded,
        iconColor: const Color(0xFF10B981),
        label: 'Steps',
        value: provider.todaySteps,
        goal: provider.userProfilee.stepsGoal,
        unit: 'steps',
      ));
      statWidgets.add(const SizedBox(height: 12));
    }
    
    // Distance and Floors row
    List<Widget> distanceRow = [];
    if (caps.hasDistance) {
      distanceRow.add(Expanded(
        child: _StatItem(
          icon: Icons.straighten_rounded,
          label: 'Distance',
          value: provider.formatDistance(provider.todayDistance),
          color: const Color(0xFF3B82F6),
        ),
      ));
    }
    if (distanceRow.isNotEmpty) {
      distanceRow.add(const SizedBox(width: 12));
      distanceRow.add(Expanded(
        child: _StatItem(
          icon: Icons.stairs_rounded,
          label: 'Floors',
          value: '${provider.todayFloors}',
          color: const Color(0xFF8B5CF6),
        ),
      ));
      statWidgets.add(Row(children: distanceRow));
      statWidgets.add(const SizedBox(height: 12));
    }
    
    // Calories (if HR available - calculated)
    if (caps.hasCalories || caps.hasHeartRate) {
      statWidgets.add(_ProgressStat(
        icon: Icons.local_fire_department_rounded,
        iconColor: const Color(0xFFF59E0B),
        label: 'Calories',
        value: provider.todayCalories.toInt(),
        goal: provider.userProfilee.caloriesGoal.toInt(),
        unit: 'kcal',
      ));
      statWidgets.add(const SizedBox(height: 12));
    }
    
    // Active Minutes
    if (caps.hasHeartRate) {
      statWidgets.add(_ProgressStat(
        icon: Icons.timer_rounded,
        iconColor: const Color(0xFF00E0FF),
        label: 'Active Minutes',
        value: provider.todayActiveMinutes,
        goal: provider.userProfilee.activeMinutesGoal,
        unit: 'min',
      ));
    }
    
    // If nothing available
    if (statWidgets.isEmpty) {
      statWidgets.add(
        Container(
          padding: const EdgeInsets.all(20),
          child: const Center(
            child: Text(
              'Device not connected',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.insights, color: Color(0xFF00E0FF), size: 16),
              SizedBox(width: 8),
              Text(
                'TODAY\'S STATS',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...statWidgets,
        ],
      ),
    );
  }
}

class _ProgressStat extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final int value;
  final int goal;
  final String unit;

  const _ProgressStat({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.goal,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    double progress = (value / goal).clamp(0.0, 1.0);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            Text(
              '$value / $goal $unit',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Stack(
          children: [
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            FractionallySizedBox(
              widthFactor: progress,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: iconColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF000000),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============== ACTIVITY SECTION ==============
class _ActivitySection extends StatelessWidget {
  final HealthDataProvider provider;
  const _ActivitySection({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.directions_run, color: Color(0xFF10B981), size: 16),
              SizedBox(width: 8),
              Text(
                'CURRENT ACTIVITY',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    provider.currentActivity.icon,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.currentActivity.displayName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    if (provider.activityDuration.inMinutes > 0)
                      Text(
                        'Duration: ${provider.formatDuration(provider.activityDuration)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade400,
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${provider.todayActiveCalories.toInt()}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  Text(
                    'active kcal',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============== HR ZONES ==============
class _HRZonesSection extends StatelessWidget {
  final HealthDataProvider provider;
  const _HRZonesSection({required this.provider});

  @override
  Widget build(BuildContext context) {
    var zones = provider.getTimeInZones();
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.favorite_rounded, color: Color(0xFFEF4444), size: 16),
              SizedBox(width: 8),
              Text(
                'HEART RATE ZONES',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ZoneRow(zone: HeartRateZone.maxEffort, duration: zones[HeartRateZone.maxEffort], color: Colors.red.shade700),
          _ZoneRow(zone: HeartRateZone.peak, duration: zones[HeartRateZone.peak], color: Colors.red),
          _ZoneRow(zone: HeartRateZone.cardio, duration: zones[HeartRateZone.cardio], color: Colors.orange),
          _ZoneRow(zone: HeartRateZone.fatBurn, duration: zones[HeartRateZone.fatBurn], color: Colors.yellow),
          _ZoneRow(zone: HeartRateZone.warmup, duration: zones[HeartRateZone.warmup], color: Colors.green),
          _ZoneRow(zone: HeartRateZone.rest, duration: zones[HeartRateZone.rest], color: Colors.grey),
        ],
      ),
    );
  }
}

class _ZoneRow extends StatelessWidget {
  final HeartRateZone zone;
  final Duration? duration;
  final Color color;

  const _ZoneRow({
    required this.zone,
    required this.duration,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    String durationText = duration != null && duration!.inSeconds > 0
        ? '${duration!.inMinutes}m'
        : '0m';
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              zone.displayName,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            durationText,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}

// ============== HEALTH TRENDS ==============
class _HealthTrendsSection extends StatelessWidget {
  final HealthDataProvider provider;
  const _HealthTrendsSection({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.show_chart_rounded, color: Color(0xFF00E0FF), size: 16),
              SizedBox(width: 8),
              Text(
                'TODAY\'S SUMMARY',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Recovery – 3 kun
              Expanded(
                child: MetricLockOverlay(
                  daysCollected: provider.daysOfData,
                  requiredDays: MetricUnlockService.kRecoveryDays,
                  metricName: 'Recovery',
                  metricIcon: '🔋',
                  borderRadius: BorderRadius.circular(10),
                  child: _SummaryItem(
                    label: 'Recovery',
                    value: provider.isRecoveryUnlocked
                        ? '${provider.recoveryScore}%'
                        : '--',
                    color: _getRecoveryColor(provider.recoveryScore),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Strain – 3 kun
              Expanded(
                child: MetricLockOverlay(
                  daysCollected: provider.daysOfData,
                  requiredDays: MetricUnlockService.kStrainDays,
                  metricName: 'Strain',
                  metricIcon: '⚡',
                  borderRadius: BorderRadius.circular(10),
                  child: _SummaryItem(
                    label: 'Strain',
                    value: provider.isStrainUnlocked
                        ? provider.strainScore.toStringAsFixed(1)
                        : '--',
                    color: const Color(0xFF00E0FF),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Sleep – 14 kun
              Expanded(
                child: MetricLockOverlay(
                  daysCollected: provider.daysOfData,
                  requiredDays: MetricUnlockService.kSleepCoachDays,
                  metricName: 'Sleep',
                  metricIcon: '🌙',
                  borderRadius: BorderRadius.circular(10),
                  child: _SummaryItem(
                    label: 'Sleep',
                    value: provider.isSleepCoachUnlocked && provider.sleepScore > 0
                        ? '${provider.sleepScore}%'
                        : '--',
                    color: const Color(0xFF6366F1),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getRecoveryColor(int score) {
    if (score >= 67) return Colors.green;
    if (score >= 34) return Colors.yellow;
    return Colors.red;
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}
