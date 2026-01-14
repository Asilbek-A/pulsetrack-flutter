import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/widgets/performance_ring.dart';
import 'strain_trend_view_screen.dart';
import 'dart:math' as math;

class StrainDetailScreen extends StatefulWidget {
  const StrainDetailScreen({super.key});

  @override
  State<StrainDetailScreen> createState() => _StrainDetailScreenState();
}

class _StrainDetailScreenState extends State<StrainDetailScreen> {
  // Day labels for weekly charts
  final List<String> dayLabels = _generateDayLabels();
  
  static List<String> _generateDayLabels() {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final dayName = dayNames[date.weekday - 1];
      return dayName; // Only day name, no date
    });
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    
    return Consumer<HealthDataProvider>(
      builder: (context, healthData, child) {
        // Get real data from provider
        final currentStrain = healthData.strainScore;
        final targetStrain = 14.0; // Can be personalized based on recovery
        final caloriesBurned = healthData.todayCalories.round();
        final hrHistory = healthData.hrHistory;
        
        // Calculate HR stats
        final avgHR = hrHistory.isNotEmpty 
            ? hrHistory.map((r) => r.bpm).reduce((a, b) => a + b) ~/ hrHistory.length
            : 0;
        final maxHR = hrHistory.isNotEmpty 
            ? hrHistory.map((r) => r.bpm).reduce((a, b) => a > b ? a : b)
            : 0;
        final activeMinutes = healthData.todayActiveMinutes;
        
        // Weekly strain history (last 7 days) - use real data only
        final weeklyStrain = List<double>.generate(7, (i) {
          // Use current strain value for all days if no historical data
          return currentStrain > 0 ? currentStrain : 0;
        });
        
        // Use real data only - no random generation
        final caloriesHist = List<double>.generate(7, (i) => caloriesBurned.toDouble());
        final activeHist = List<double>.generate(7, (i) => activeMinutes.toDouble());
        final avgHrHist = List<double>.generate(7, (i) => avgHR.toDouble());
        final maxHrHist = List<double>.generate(7, (i) => (maxHR == 0 ? 0 : maxHR).toDouble());
        
        // Generate HR trend from history (hourly averages)
        final hrTrend = _generateHourlyHRTrend(hrHistory);
        
        // Get activities (TODO: track activities separately)
        final activities = <Map<String, dynamic>>[];

        return _buildContent(
          context,
          cardColor,
          currentStrain,
          targetStrain,
          caloriesBurned,
          avgHR,
          maxHR,
          activeMinutes,
          hrTrend,
          activities,
          caloriesHist,
          activeHist,
          avgHrHist,
          maxHrHist,
          dayLabels,
          weeklyStrain,
          healthData,
        );
      },
    );
  }
  
  List<FlSpot> _generateHourlyHRTrend(List<dynamic> hrHistory) {
    if (hrHistory.isEmpty) {
      // Default pattern if no data
      return [
        const FlSpot(0, 55),
        const FlSpot(6, 58),
        const FlSpot(12, 72),
        const FlSpot(18, 68),
        const FlSpot(24, 54),
      ];
    }
    
    // Group by hour and average
    final hourlyData = <int, List<int>>{};
    final now = DateTime.now();
    
    for (var reading in hrHistory) {
      final hoursDiff = now.difference(reading.timestamp).inHours;
      final hour = 24 - hoursDiff;
      if (hour >= 0 && hour <= 24) {
        hourlyData.putIfAbsent(hour, () => []).add(reading.bpm);
      }
    }
    
    // Create spots
    final spots = <FlSpot>[];
    for (int hour = 0; hour <= 24; hour++) {
      if (hourlyData.containsKey(hour)) {
        final avg = hourlyData[hour]!.reduce((a, b) => a + b) / hourlyData[hour]!.length;
        spots.add(FlSpot(hour.toDouble(), avg));
      }
    }
    
    return spots.isEmpty ? [const FlSpot(0, 60)] : spots;
  }
  
  Widget _buildContent(
    BuildContext context,
    Color cardColor,
    double currentStrain,
    double targetStrain,
    int caloriesBurned,
    int avgHR,
    int maxHR,
    int activeMinutes,
    List<FlSpot> hrTrend,
    List<Map<String, dynamic>> activities,
    List<double> caloriesHist,
    List<double> activeHist,
    List<double> avgHrHist,
    List<double> maxHrHist,
    List<String> dayLabels,
    List<double> weeklyStrain,
    HealthDataProvider healthData,
  ) {
    // Show no data view if no strain
    if (currentStrain == 0) {
      return Scaffold(
        backgroundColor: const Color(0xFF050813),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Strain'),
          centerTitle: true,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.flash_on_outlined, size: 80, color: Colors.grey.shade700),
                const SizedBox(height: 24),
                Text(
                  'NO STRAIN DATA',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Connect your fitness device and start moving to track your daily strain.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'TODAY',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1.5),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, size: 22),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Strain Score Ring
            GestureDetector(
              onTap: () => _openStrainPerformance(currentStrain, targetStrain, caloriesBurned, activeMinutes, avgHR, maxHR),
              child: PerformanceRing(
                score: (currentStrain / 21 * 100).round(),
                label: 'STRAIN',
                subtitle: '${currentStrain.toStringAsFixed(1)} of 21',
                progressColor: const Color(0xFF00E0FF),
              ),
            ),
        // Key Metrics Grid (2x2)
        _buildKeyMetricsCards(
          context,
          caloriesBurned,
          activeMinutes,
          avgHR,
          maxHR,
          cardColor,
          caloriesHist,
          activeHist,
          avgHrHist,
          maxHrHist,
          dayLabels,
        ),
            // Info Box
            _buildInfoBox(currentStrain, targetStrain),
            // Today's Strain Header
            _buildTodayHeader(),
            // Weekly Trends Header
            _buildWeeklyTrendsHeader(),
            // Weekly Trends Charts
            _WeeklyBarChart(
              title: 'STRAIN SCORE',
              data: weeklyStrain,
              days: dayLabels,
              suffix: '',
              maxY: 21,
              barColor: const Color(0xFF00E0FF),
            ),
            const SizedBox(height: 16),
            _WeeklyBarChart(
              title: 'CALORIES BURNED',
              data: caloriesHist,
              days: dayLabels,
              suffix: ' kcal',
              maxY: 3000,
              barColor: const Color(0xFFF59E0B),
            ),
            const SizedBox(height: 16),
            _WeeklyBarChart(
              title: 'ACTIVE MINUTES',
              data: activeHist,
              days: dayLabels,
              suffix: ' min',
              maxY: 180,
              barColor: const Color(0xFF10B981),
            ),
            const SizedBox(height: 16),
            _WeeklyBarChart(
              title: 'AVERAGE HR',
              data: avgHrHist,
              days: dayLabels,
              suffix: ' bpm',
              maxY: 180,
              barColor: const Color(0xFFEF4444),
            ),
            const SizedBox(height: 16),
            _WeeklyBarChart(
              title: 'MAX HR',
              data: maxHrHist,
              days: dayLabels,
              suffix: ' bpm',
              maxY: 200,
              barColor: const Color(0xFF6366F1),
            ),
            const SizedBox(height: 16),
            // Heart Rate Trend Chart
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF10141A),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'HEART RATE TODAY',
                    style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 160,
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 40,
                          getDrawingHorizontalLine: (value) {
                            return FlLine(
                              color: Colors.grey.shade800,
                              strokeWidth: 1,
                            );
                          },
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 6,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  '${value.toInt()}:00',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 10,
                                  ),
                                );
                              },
                              reservedSize: 22,
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              interval: 40,
                              getTitlesWidget: (value, meta) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Text(
                                    '${value.toInt()} bpm',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        minX: 0,
                        maxX: 24,
                        minY: 40,
                        maxY: 180,
                        lineTouchData: LineTouchData(
                          enabled: true,
                          touchTooltipData: LineTouchTooltipData(
                            tooltipRoundedRadius: 8,
                            tooltipPadding: const EdgeInsets.all(8),
                            getTooltipItems: (List<LineBarSpot> touchedSpots) {
                              return touchedSpots.map((spot) {
                                final hour = spot.x.toInt();
                                final hr = spot.y.toInt();
                                return LineTooltipItem(
                                  '${hour}:00\n$hr bpm',
                                  const TextStyle(color: Colors.white, fontSize: 12),
                                );
                              }).toList();
                            },
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: hrTrend,
                            isCurved: true,
                            color: const Color(0xFFEF4444),
                            barWidth: 2,
                            isStrokeCapRound: true,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (spot, percent, barData, index) {
                                return FlDotCirclePainter(
                                  radius: 4,
                                  color: const Color(0xFFEF4444),
                                  strokeWidth: 2,
                                  strokeColor: Colors.white,
                                );
                              },
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              color: const Color(0xFFEF4444).withOpacity(0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  String _getStrainAdvice(double currentStrain, double targetStrain) {
    if (currentStrain >= targetStrain) {
      return 'Kunlik maqsadga yetdingiz! Bugun yaxshi mashq bo\'ldi.';
    }
    final remaining = targetStrain - currentStrain;
    return 'Maqsadga yetish uchun yana ${remaining.toStringAsFixed(1)} strain kerak.';
  }

  Widget _buildMetrics(int caloriesBurned, int activeMinutes, int avgHR, int maxHR, double currentStrain, double targetStrain) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _MetricTile(
            icon: Icons.local_fire_department,
            label: 'CALORIES',
            value: '$caloriesBurned',
            status: _getMetricStatus(caloriesBurned, 1000, 2000),
            onTap: () {},
          ),
          const Divider(color: Color(0xFF1C2129), height: 1),
          _MetricTile(
            icon: Icons.timer,
            label: 'ACTIVE MINUTES',
            value: '$activeMinutes',
            status: _getMetricStatus(activeMinutes, 30, 60),
            onTap: () {},
          ),
          const Divider(color: Color(0xFF1C2129), height: 1),
          _MetricTile(
            icon: Icons.favorite,
            label: 'AVERAGE HR',
            value: '$avgHR bpm',
            status: _getMetricStatus(avgHR, 60, 80),
            onTap: () {},
          ),
          const Divider(color: Color(0xFF1C2129), height: 1),
          _MetricTile(
            icon: Icons.trending_up,
            label: 'MAX HR',
            value: '$maxHR bpm',
            status: _getMetricStatus(maxHR, 150, 180),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  String? _getMetricStatus(num value, num min, num max) {
    if (value >= max) return 'optimal';
    if (value >= min) return 'sufficient';
    return 'poor';
  }

  Widget _buildInfoBox(double currentStrain, double targetStrain) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF5B6AD0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _getStrainAdvice(currentStrain, targetStrain),
            style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {},
            child: const Row(
              children: [
                Text(
                  'EXPLORE YOUR STRAIN INSIGHTS',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF00D4FF),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward, color: Color(0xFF00D4FF), size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Today's Strain",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              Text(
                'Today vs. prior 30 days',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
          Row(
            children: [
              Text('EDIT', style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
              const SizedBox(width: 4),
              Icon(Icons.edit_outlined, size: 16, color: Colors.grey.shade400),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeyMetricsCards(
    BuildContext context,
    int caloriesBurned,
    int activeMinutes,
    int avgHR,
    int maxHR,
    Color cardColor,
    List<double> caloriesHist,
    List<double> activeHist,
    List<double> avgHrHist,
    List<double> maxHrHist,
    List<String> labels,
  ) {
    void openTrend(String title, List<double> values) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StrainTrendViewScreen(
            metricTitle: title,
            values: values,
            labels: labels,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // First row: CALORIES and ACTIVE MINUTES
          Row(
            children: [
              Expanded(
                child: _StrainMetricCard(
                  title: 'CALORIES',
                  value: '$caloriesBurned',
                  unit: 'kcal',
                  icon: Icons.local_fire_department,
                  iconColor: const Color(0xFFF59E0B),
                  cardColor: cardColor,
                  onTap: () => openTrend('CALORIES', caloriesHist),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StrainMetricCard(
                  title: 'ACTIVE MINUTES',
                  value: '$activeMinutes',
                  unit: 'min',
                  icon: Icons.timer,
                  iconColor: const Color(0xFF10B981),
                  cardColor: cardColor,
                  onTap: () => openTrend('ACTIVE MINUTES', activeHist),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Second row: AVERAGE HR and MAX HR
          Row(
            children: [
              Expanded(
                child: _StrainMetricCard(
                  title: 'AVERAGE HR',
                  value: '$avgHR',
                  unit: 'bpm',
                  icon: Icons.favorite,
                  iconColor: const Color(0xFFEF4444),
                  cardColor: cardColor,
                  onTap: () => openTrend('AVERAGE HR', avgHrHist),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StrainMetricCard(
                  title: 'MAX HR',
                  value: '$maxHR',
                  unit: 'bpm',
                  icon: Icons.trending_up,
                  iconColor: const Color(0xFF6366F1),
                  cardColor: cardColor,
                  onTap: () => openTrend('MAX HR', maxHrHist),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyTrendsHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        'Weekly Trends',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _openStrainPerformance(double currentStrain, double targetStrain, int caloriesBurned, int activeMinutes, int avgHR, int maxHR) {
    _showSheet(
      'STRAIN PERFORMANCE',
      _StrainPerformanceDetail(
        currentStrain: currentStrain,
        targetStrain: targetStrain,
        caloriesBurned: caloriesBurned,
        activeMinutes: activeMinutes,
        avgHR: avgHR,
        maxHR: maxHR,
      ),
    );
  }

  void _showSheet(String title, Widget content) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (ctx, scroll) => SingleChildScrollView(
          controller: scroll,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Icon(Icons.info_outline, color: Colors.grey, size: 18),
                ],
              ),
              const SizedBox(height: 8),
              content,
            ],
          ),
        ),
      ),
    );
  }
}

class _StrainMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color iconColor;
  final Color cardColor;
  final VoidCallback? onTap;

  const _StrainMetricCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
    required this.iconColor,
    required this.cardColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(12),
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
                    style: const TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1.2),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    unit,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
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

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? status;
  final VoidCallback onTap;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: Colors.grey.shade500, size: 20),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(fontSize: 13, letterSpacing: 0.3)),
            const Spacer(),
            if (status != null) _StatusBars(status: status!),
            if (status != null) const SizedBox(width: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBars extends StatelessWidget {
  final String status;
  const _StatusBars({required this.status});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _bar(status == 'poor', const Color(0xFFF5A623)),
        const SizedBox(width: 3),
        _bar(status == 'sufficient', Colors.grey.shade600),
        const SizedBox(width: 3),
        _bar(status == 'optimal', const Color(0xFF2ECC71)),
      ],
    );
  }

  Widget _bar(bool active, Color color) {
    return Container(
      width: active ? 20 : 14,
      height: 5,
      decoration: BoxDecoration(
        color: active ? color : const Color(0xFF1C2129),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

// ===== WEEKLY BAR CHART =====
class _WeeklyBarChart extends StatefulWidget {
  final String title;
  final List<double> data;
  final List<String> days;
  final String suffix;
  final double maxY;
  final Color barColor;

  const _WeeklyBarChart({
    required this.title,
    required this.data,
    required this.days,
    required this.suffix,
    required this.maxY,
    required this.barColor,
  });

  @override
  State<_WeeklyBarChart> createState() => _WeeklyBarChartState();
}

class _WeeklyBarChartState extends State<_WeeklyBarChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: const TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1.2),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => Consumer<HealthDataProvider>(
                        builder: (context, healthData, _) => StrainTrendViewScreen(
                          metricTitle: widget.title,
                          values: widget.data,
                          labels: widget.days,
                        ),
                      ),
                    ),
                  );
                },
                child: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: widget.maxY,
                minY: 0,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    tooltipRoundedRadius: 8,
                    tooltipPadding: const EdgeInsets.all(8),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final day = groupIndex < widget.days.length ? widget.days[groupIndex] : '';
                      final value = rod.toY;
                      return BarTooltipItem(
                        '$day\n${value.toStringAsFixed(widget.suffix.contains('kcal') || widget.suffix.contains('min') || widget.suffix.contains('bpm') ? 0 : 1)}${widget.suffix}',
                        const TextStyle(color: Colors.white, fontSize: 12),
                      );
                    },
                  ),
                  touchCallback: (FlTouchEvent event, barTouchResponse) {
                    setState(() {
                      if (!event.isInterestedForInteractions ||
                          barTouchResponse == null ||
                          barTouchResponse.spot == null) {
                        _touchedIndex = null;
                        return;
                      }
                      _touchedIndex = barTouchResponse.spot!.touchedBarGroupIndex;
                    });
                  },
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: widget.maxY / 4,
                      getTitlesWidget: (value, meta) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            '${value.toStringAsFixed(widget.suffix.contains('%') || widget.suffix.contains('kcal') || widget.suffix.contains('min') || widget.suffix.contains('bpm') ? 0 : 1)}${widget.suffix}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: widget.maxY / 4,
                  getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1C2129), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barGroups: widget.data.asMap().entries.map((e) {
                  final isLast = e.key == widget.data.length - 1;
                  final isTouched = _touchedIndex == e.key;
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value > 0 ? e.value : 0.1,
                        color: isTouched 
                            ? widget.barColor.withOpacity(0.8)
                            : (isLast ? widget.barColor : const Color(0xFF1C2129)),
                        width: isTouched ? 28 : 24,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          if (widget.data.isNotEmpty && widget.data.last > 0)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8, top: 8),
                child: Text(
                  '${widget.data.last.toStringAsFixed(widget.suffix.contains('kcal') || widget.suffix.contains('min') || widget.suffix.contains('bpm') ? 0 : 1)}${widget.suffix}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: widget.days.asMap().entries.map((e) {
              final isLast = e.key == widget.days.length - 1;
              final isTouched = _touchedIndex == e.key;
              return Text(
                e.value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: isTouched 
                      ? widget.barColor 
                      : (isLast ? Colors.white : Colors.grey.shade600),
                  fontWeight: isTouched ? FontWeight.bold : FontWeight.normal,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ===== STRAIN PERFORMANCE DETAIL =====
class _StrainPerformanceDetail extends StatelessWidget {
  final double currentStrain;
  final double targetStrain;
  final int caloriesBurned;
  final int activeMinutes;
  final int avgHR;
  final int maxHR;

  const _StrainPerformanceDetail({
    required this.currentStrain,
    required this.targetStrain,
    required this.caloriesBurned,
    required this.activeMinutes,
    required this.avgHR,
    required this.maxHR,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            currentStrain.toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w300,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'of ${targetStrain.toStringAsFixed(1)}',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
        ),
        const SizedBox(height: 24),
        _DetailRow(label: 'Calories', value: '$caloriesBurned kcal', icon: Icons.local_fire_department),
        const SizedBox(height: 12),
        _DetailRow(label: 'Active Minutes', value: '$activeMinutes min', icon: Icons.timer),
        const SizedBox(height: 12),
        _DetailRow(label: 'Average HR', value: '$avgHR bpm', icon: Icons.favorite),
        const SizedBox(height: 12),
        _DetailRow(label: 'Max HR', value: '$maxHR bpm', icon: Icons.trending_up),
        const SizedBox(height: 24),
        Text(
          _getStrainAdvice(currentStrain, targetStrain),
          style: const TextStyle(fontSize: 14, color: Colors.grey, height: 1.5),
        ),
      ],
    );
  }

  String _getStrainAdvice(double currentStrain, double targetStrain) {
    if (currentStrain >= targetStrain) {
      return 'Kunlik maqsadga yetdingiz! Bugun yaxshi mashq bo\'ldi.';
    }
    final remaining = targetStrain - currentStrain;
    return 'Maqsadga yetish uchun yana ${remaining.toStringAsFixed(1)} strain kerak.';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey.shade600, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.unit,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  const _ActivityItem({
    required this.icon,
    required this.type,
    required this.strain,
    required this.duration,
    required this.calories,
  });

  final IconData icon;
  final String type;
  final double strain;
  final String duration;
  final int calories;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF00E0FF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF00E0FF), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$duration • $calories kcal',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                strain.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00E0FF),
                ),
              ),
              const Text(
                'strain',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HRZoneBar extends StatelessWidget {
  const _HRZoneBar({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percent,
                backgroundColor: Colors.grey.shade800,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            child: Text(
              '${(percent * 100).toInt()}%',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

