import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/models/health_data.dart';
import '../../../core/widgets/performance_ring.dart';
import 'strain_trend_view_screen.dart';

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
        
        // Weekly history (last 7 days) — real data from dailyHistory
        final history = healthData.dailyHistory;
        final now = DateTime.now();

        // Helper: find DailySummary for a given daysAgo offset
        DailySummary? findDay(int daysAgo) {
          final date = DateTime(now.year, now.month, now.day)
              .subtract(Duration(days: daysAgo));
          try {
            return history.firstWhere((s) =>
                s.date.year == date.year &&
                s.date.month == date.month &&
                s.date.day == date.day);
          } catch (_) {
            return null;
          }
        }

        // Index 0 = 6 days ago, index 6 = today
        final weeklyStrain = List<double>.generate(7, (i) {
          final d = findDay(6 - i);
          return d?.strainScore ?? (i == 6 ? currentStrain : 0.0);
        });
        final caloriesHist = List<double>.generate(7, (i) {
          final d = findDay(6 - i);
          return d?.calories ?? (i == 6 ? caloriesBurned.toDouble() : 0.0);
        });
        final activeHist = List<double>.generate(7, (i) {
          final d = findDay(6 - i);
          return d?.activeMinutes.toDouble() ??
              (i == 6 ? activeMinutes.toDouble() : 0.0);
        });
        final avgHrHist = List<double>.generate(7, (i) {
          final d = findDay(6 - i);
          return d?.avgHR.toDouble() ?? (i == 6 ? avgHR.toDouble() : 0.0);
        });
        final maxHrHist = List<double>.generate(7, (i) {
          final d = findDay(6 - i);
          return d?.maxHR.toDouble() ?? (i == 6 ? maxHR.toDouble() : 0.0);
        });
        
        // Generate HR trend from history (hourly averages)
        final hrTrend = _generateHourlyHRTrend(hrHistory);
        
        // Build activities list from today's DailySummary + current activity
        final todaySummary = healthData.lastDailySummary;
        final rawActivities = todaySummary?.activities ?? [];
        final activities = rawActivities.map((a) {
          String typeLabel;
          switch (a.type) {
            case ActivityType.running:   typeLabel = 'Running';   break;
            case ActivityType.cycling:   typeLabel = 'Cycling';   break;
            case ActivityType.swimming:  typeLabel = 'Swimming';  break;
            case ActivityType.workout:   typeLabel = 'Workout';   break;
            case ActivityType.walking:   typeLabel = 'Walking';   break;
            default:                     typeLabel = 'Activity';  break;
          }
          return <String, dynamic>{
            'type': typeLabel,
            'duration': a.activeMinutes,
            'calories': a.calories.round(),
            'avgHR': a.avgHeartRate ?? 0,
          };
        }).toList();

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
      // No data — return empty (chart will show "No data")
      return [];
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
    
    return spots; // Return empty list if no data — chart handles it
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
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Strain', style: TextStyle(fontSize: 14, letterSpacing: 1)),
          centerTitle: true,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.flash_on_outlined, size: 64, color: const Color(0xFF333333)),
                const SizedBox(height: 24),
                const Text(
                  'NO STRAIN DATA',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF444444),
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Connect your fitness device and start moving to track your daily strain.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF444444),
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
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'STRAIN',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded, size: 20, color: Color(0xFF666666)),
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
            // Today's Activities
            _buildActivitiesCard(activities, cardColor),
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
                  if (hrTrend.isEmpty)
                    SizedBox(
                      height: 160,
                      child: Center(
                        child: Text('No heart rate data yet', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      ),
                    )
                  else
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
      return 'You reached your daily goal! Great workout today.';
    }
    final remaining = targetStrain - currentStrain;
    return 'You need ${remaining.toStringAsFixed(1)} more strain to reach your goal.';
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
                  icon: Icons.favorite_rounded,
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
                  icon: Icons.flash_on_rounded,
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

  Widget _buildActivitiesCard(List<Map<String, dynamic>> activities, Color cardColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Icon(Icons.directions_run,
                      color: Color(0xFF00E0FF), size: 16),
                  SizedBox(width: 8),
                  Text(
                    "TODAY'S ACTIVITIES",
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.6,
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (activities.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: Row(
                  children: [
                    Icon(Icons.bar_chart,
                        color: Colors.grey.shade700, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      'No activities recorded today',
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              ...activities.map((a) {
                final type = a['type'] as String;
                final dur = a['duration'] as int;
                final cal = a['calories'] as int;
                final hr = a['avgHR'] as int;
                return Column(
                  children: [
                    const Divider(
                        color: Color(0xFF1A1A1A), height: 1, indent: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF00E0FF).withOpacity(0.12),
                            ),
                            child: const Icon(Icons.flash_on,
                                color: Color(0xFF00E0FF), size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  type,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${dur}min${hr > 0 ? '  •  $hr bpm avg' : ''}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '$cal kcal',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF00E0FF),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            const SizedBox(height: 4),
          ],
        ),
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF10141A),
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
                      letterSpacing: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.chevron_right, size: 16, color: Colors.grey.shade700),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w300,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                    overflow: TextOverflow.ellipsis,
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
          ],
        ),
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
                  getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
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
                            : (isLast ? widget.barColor : const Color(0xFF1A1A1A)),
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
        _DetailRow(label: 'Calories', value: '$caloriesBurned kcal', icon: Icons.local_fire_department_rounded),
        const SizedBox(height: 12),
        _DetailRow(label: 'Active Minutes', value: '$activeMinutes min', icon: Icons.timer_rounded),
        const SizedBox(height: 12),
        _DetailRow(label: 'Average HR', value: '$avgHR bpm', icon: Icons.favorite_rounded),
        const SizedBox(height: 12),
        _DetailRow(label: 'Max HR', value: '$maxHR bpm', icon: Icons.flash_on_rounded),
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
      return 'You reached your daily goal! Great workout today.';
    }
    final remaining = targetStrain - currentStrain;
    return 'You need ${remaining.toStringAsFixed(1)} more strain to reach your goal.';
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


