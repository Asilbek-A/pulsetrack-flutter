import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/models/health_data.dart';
import '../../../core/models/device_capabilities.dart';

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthDataProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF0D1117),
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                // Header
                SliverToBoxAdapter(
                  child: _Header(isConnected: provider.isConnected),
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
        color: const Color(0xFF1C2128),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.favorite, color: Colors.blue, size: 32),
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
    
    final maxHR = recent.map((r) => r.bpm).reduce((a, b) => a > b ? a : b);
    final minHR = recent.map((r) => r.bpm).reduce((a, b) => a < b ? a : b);
    final range = (maxHR - minHR).clamp(20, 100);
    
    return CustomPaint(
      painter: _HRChartPainter(
        data: List<double>.from(recent.map((r) => r.bpm.toDouble())),
        maxValue: maxHR + 10,
        minValue: (minHR - 10).clamp(0, 200),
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
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final stepX = size.width / (data.length - 1);
    final range = maxValue - minValue;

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

  @override
  Widget build(BuildContext context) {
    final caps = provider.capabilities;
    
    // Build metrics grid (2 columns) - matching screenshot 2
    List<Widget> metricCards = [];
    
    // Respiratory Rate
    if (caps.hasRespiratoryRate && provider.currentRespiratoryRate != null) {
      final resp = provider.currentRespiratoryRate!;
      final status = resp < 13.8 ? 'low < 13.8' : (resp <= 20 ? 'normal' : 'high');
      metricCards.add(_HealthMetricCard(
        icon: Icons.air,
        iconColor: Colors.green,
        title: 'Respiratory Rate',
        value: resp.toStringAsFixed(1),
        unit: 'rpm',
        status: status,
        statusColor: Colors.green,
      ));
    }
    
    // SpO2
    if (caps.hasSpO2 && provider.currentSpO2 != null) {
      final spo2 = provider.currentSpO2!;
      final status = spo2 >= 95 && spo2 <= 100 ? 'within 95% - 100%' : 'low';
      metricCards.add(_HealthMetricCard(
        icon: Icons.water_drop,
        iconColor: Colors.red,
        title: 'Blood Oxygen (SpO₂)',
        value: '$spo2',
        unit: '%',
        status: status,
        statusColor: spo2 >= 95 ? Colors.green : Colors.orange,
      ));
    }
    
    // RHR
    if (caps.hasHeartRate) {
      final rhr = provider.userProfile.restingHR;
      final status = rhr >= 56 && rhr <= 61 ? 'within 56 - 61' : 'outside range';
      metricCards.add(_HealthMetricCard(
        icon: Icons.favorite,
        iconColor: Colors.red,
        title: 'RHR',
        value: '$rhr',
        unit: 'bpm',
        status: status,
        statusColor: Colors.green,
      ));
    }
    
    // HRV (normalized 0–100 score)
    if (caps.hasHRV && provider.currentHRV != null) {
      final hrvScore = provider.hrvScore; // 0–100
      final status = (hrvScore >= 60 && hrvScore <= 80)
          ? 'near optimal'
          : (hrvScore > 80 ? 'high' : 'low');
      metricCards.add(_HealthMetricCard(
        icon: Icons.bolt,
        iconColor: Colors.yellow,
        title: 'HRV SCORE',
        value: hrvScore.toStringAsFixed(0),
        unit: '', // score, not ms
        status: status,
        statusColor: Colors.green,
      ));
    }
    
    // Skin Temperature
    if (caps.hasTemperature && provider.currentTemperature != null) {
      final temp = provider.currentTemperature! - 36.5; // Baseline
      final status = temp >= -0.4 && temp <= 0.6 ? 'within -0.4 to +0.6' : 'outside range';
      metricCards.add(_HealthMetricCard(
        icon: Icons.thermostat,
        iconColor: Colors.orange,
        title: 'Skin Temp (from Baseline)',
        value: temp >= 0 ? '+${temp.toStringAsFixed(1)}' : temp.toStringAsFixed(1),
        unit: '°C',
        status: status,
        statusColor: Colors.green,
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
        color: const Color(0xFF1C2128),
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1117),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF1C2129), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade400,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.check_circle, color: statusColor, size: 14),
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
        icon: Icons.directions_walk,
        iconColor: Colors.green,
        label: 'Steps',
        value: provider.todaySteps,
        goal: provider.userProfile.stepsGoal,
        unit: 'steps',
      ));
      statWidgets.add(const SizedBox(height: 12));
    }
    
    // Distance and Floors row
    List<Widget> distanceRow = [];
    if (caps.hasDistance) {
      distanceRow.add(Expanded(
        child: _StatItem(
          icon: Icons.straighten,
          label: 'Distance',
          value: provider.formatDistance(provider.todayDistance),
          color: Colors.blue,
        ),
      ));
    }
    if (distanceRow.isNotEmpty) {
      distanceRow.add(const SizedBox(width: 12));
      distanceRow.add(Expanded(
        child: _StatItem(
          icon: Icons.stairs,
          label: 'Floors',
          value: '${provider.todayFloors}',
          color: Colors.purple,
        ),
      ));
      statWidgets.add(Row(children: distanceRow));
      statWidgets.add(const SizedBox(height: 12));
    }
    
    // Calories (if HR available - calculated)
    if (caps.hasCalories || caps.hasHeartRate) {
      statWidgets.add(_ProgressStat(
        icon: Icons.local_fire_department,
        iconColor: Colors.orange,
        label: 'Calories',
        value: provider.todayCalories.toInt(),
        goal: provider.userProfile.caloriesGoal.toInt(),
        unit: 'kcal',
      ));
      statWidgets.add(const SizedBox(height: 12));
    }
    
    // Active Minutes
    if (caps.hasHeartRate) {
      statWidgets.add(_ProgressStat(
        icon: Icons.timer,
        iconColor: Colors.cyan,
        label: 'Active Minutes',
        value: provider.todayActiveMinutes,
        goal: provider.userProfile.activeMinutesGoal,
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
              'Qurilma ulanmagan',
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
        color: const Color(0xFF1C2128),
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
        color: const Color(0xFF0D1117),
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
        color: const Color(0xFF1C2128),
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
        color: const Color(0xFF1C2128),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.monitor_heart, color: Colors.red, size: 16),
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
        color: const Color(0xFF1C2128),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.trending_up, color: Color(0xFF00E0FF), size: 16),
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
              _SummaryItem(
                label: 'Recovery',
                value: '${provider.recoveryScore}%',
                color: _getRecoveryColor(provider.recoveryScore),
              ),
              const SizedBox(width: 16),
              _SummaryItem(
                label: 'Strain',
                value: provider.strainScore.toStringAsFixed(1),
                color: const Color(0xFF00E0FF),
              ),
              const SizedBox(width: 16),
              _SummaryItem(
                label: 'Sleep',
                value: provider.sleepScore > 0 ? '${provider.sleepScore}%' : '--',
                color: const Color(0xFF6366F1),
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
    return Expanded(
      child: Container(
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
      ),
    );
  }
}
