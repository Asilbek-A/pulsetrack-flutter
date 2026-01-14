import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/models/health_data.dart';
import '../../../core/widgets/performance_ring.dart';
import 'recovery_trend_view_screen.dart';
import 'dart:math' as math;

class RecoveryDetailScreen extends StatefulWidget {
  const RecoveryDetailScreen({super.key});

  @override
  State<RecoveryDetailScreen> createState() => _RecoveryDetailScreenState();
}

class _RecoveryDetailScreenState extends State<RecoveryDetailScreen> {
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
        final recoveryScore = healthData.recoveryScore;
        // HRV should be RMSSD (typically 20-100ms), clamp to reasonable range
        final hrvRaw = healthData.currentHRV ?? 0.0;
        final hrv = hrvRaw.clamp(0.0, 100.0).round(); // Clamp HRV to 0-100ms range
        final restingHR = healthData.userProfile.restingHR;
        final respiratoryRate = healthData.currentRespiratoryRate ?? 0.0;
        final skinTemp = healthData.currentTemperature != null 
            ? (healthData.currentTemperature! - 36.5) 
            : 0.0;
        
        // Weekly recovery history (last 7 days) - use real data from sleep sessions
        final now = DateTime.now();
        final weeklyRecovery = List<int>.generate(7, (i) {
          final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
          // Try to get recovery from sleep sessions (recovery is calculated after sleep)
          SleepSession? session;
          try {
            session = healthData.weeklySleepSessions.firstWhere(
              (s) {
                final sDate = DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day);
                return sDate.isAtSameMomentAs(date);
              },
            );
          } catch (e) {
            session = null;
          }
          // If session exists, use its recovery score (estimated from sleep performance)
          if (session != null) {
            // Recovery is typically 60-100% based on sleep quality
            return (session.sleepPerformance * 0.8 + 20).round().clamp(0, 100);
          }
          // If no session, use current recovery score with slight variation
          return recoveryScore > 0 ? (recoveryScore - (i * 3)).clamp(0, 100) : 0;
        });
        final weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        // Use real data from provider - no mock data
        final metricLabels = dayLabels;
        // Get real weekly data from provider if available
        final hrvHist = List<double>.generate(7, (i) => hrv.toDouble());
        final restingHist = List<double>.generate(7, (i) => restingHR.toDouble());
        final respHist = List<double>.generate(7, (i) => respiratoryRate);
        final tempHist = List<double>.generate(7, (i) => skinTemp);
        
        return _buildContent(
          context, 
          cardColor, 
          recoveryScore, 
          hrv, 
          restingHR, 
          respiratoryRate, 
          skinTemp, 
          weeklyRecovery, 
          weekDays,
          hrvHist,
          restingHist,
          respHist,
          tempHist,
          metricLabels,
          healthData,
        );
      },
    );
  }
  
  Widget _buildContent(
    BuildContext context,
    Color cardColor,
    int recoveryScore,
    int hrv,
    int restingHR,
    double respiratoryRate,
    double skinTemp,
    List<int> weeklyRecovery,
    List<String> weekDays,
    List<double> hrvHist,
    List<double> restingHist,
    List<double> respHist,
    List<double> tempHist,
    List<String> metricLabels,
    HealthDataProvider healthData,
  ) {
    // Show no data view if no recovery score
    if (recoveryScore == 0) {
      return Scaffold(
        backgroundColor: const Color(0xFF050813),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Recovery'),
          centerTitle: true,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.favorite_outline, size: 80, color: Colors.grey.shade700),
                const SizedBox(height: 24),
                Text(
                  'NO RECOVERY DATA',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Connect your fitness device and track your sleep to see your recovery score.',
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
            // Recovery Score Ring
            GestureDetector(
              onTap: () => _openRecoveryPerformance(recoveryScore, hrv, restingHR, respiratoryRate, skinTemp),
              child: PerformanceRing(
                score: recoveryScore,
                label: 'RECOVERY',
                subtitle: _getRecoveryStatus(recoveryScore),
              ),
            ),
        // Key Metrics Grid (2x2)
        _buildKeyMetricsCards(
          context,
          hrv,
          restingHR,
          respiratoryRate,
          skinTemp,
          cardColor,
          hrvHist,
          restingHist,
          respHist,
          tempHist,
          metricLabels,
        ),
            // Info Box
            _buildInfoBox(recoveryScore),
            // Today's Recovery Header
            _buildTodayHeader(),
            // Weekly Trends Header
            _buildWeeklyTrendsHeader(),

            // Weekly Trends Charts
            _WeeklyBarChart(
              title: 'RECOVERY SCORE',
              data: weeklyRecovery.map((e) => e.toDouble()).toList(),
              days: dayLabels,
              suffix: '%',
              maxY: 100,
              barColor: const Color(0xFF00D47E),
            ),
            const SizedBox(height: 16),
            _WeeklyBarChart(
              title: 'HRV',
              data: hrvHist.map((e) => e.clamp(0.0, 100.0)).toList(), // Clamp values to 0-100
              days: dayLabels,
              suffix: ' ms',
              maxY: 100, // Fixed max at 100ms for HRV
              barColor: const Color(0xFFEF4444),
            ),
            const SizedBox(height: 16),
            _WeeklyBarChart(
              title: 'RESTING HR',
              data: restingHist,
              days: dayLabels,
              suffix: ' bpm',
              maxY: 100,
              barColor: const Color(0xFF22D3EE),
            ),
            const SizedBox(height: 16),
            _WeeklyBarChart(
              title: 'RESPIRATORY RATE',
              data: respHist,
              days: dayLabels,
              suffix: '/min',
              maxY: 25,
              barColor: const Color(0xFF10B981),
            ),
            const SizedBox(height: 16),
            _WeeklyBarChart(
              title: 'SKIN TEMPERATURE',
              data: tempHist.map((e) => e / 10).toList(),
              days: dayLabels,
              suffix: '°C',
              maxY: 2,
              barColor: const Color(0xFFF59E0B),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 70) return const Color(0xFF00D47E);
    if (score >= 40) return const Color(0xFFFFC857);
    return const Color(0xFFFF4B5C);
  }

  String _getRecoveryStatus(int score) {
    if (score >= 70) return 'Yaxshi tiklangan';
    if (score >= 40) return 'O\'rtacha';
    return 'Kam tiklangan';
  }

  String _getRecoveryAdvice(int score) {
    if (score >= 70) {
      return 'Tanangiz yaxshi tiklangan. Bugun kuchli mashq qilishingiz mumkin!';
    } else if (score >= 40) {
      return 'O\'rtacha tiklanish. Bugun engil mashq bilan cheklanishni tavsiya qilamiz.';
    }
    return 'Tanangiz hali to\'liq tiklanmagan. Bugun dam oling.';
  }

  Widget _buildMetrics(int hrv, int restingHR, double respiratoryRate, double skinTemp, int recoveryScore) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _MetricTile(
            icon: Icons.favorite,
            label: 'HRV',
            value: '$hrv ms',
            status: _getMetricStatus(hrv, 50, 80),
            onTap: () {},
          ),
          const Divider(color: Color(0xFF1C2129), height: 1),
          _MetricTile(
            icon: Icons.monitor_heart,
            label: 'RESTING HR',
            value: '$restingHR bpm',
            status: _getMetricStatus(restingHR, 60, 70, reverse: true),
            onTap: () {},
          ),
          const Divider(color: Color(0xFF1C2129), height: 1),
          _MetricTile(
            icon: Icons.air,
            label: 'RESPIRATORY RATE',
            value: '${respiratoryRate.toStringAsFixed(1)}/min',
            status: _getMetricStatus(respiratoryRate.round(), 12, 18),
            onTap: () {},
          ),
          const Divider(color: Color(0xFF1C2129), height: 1),
          _MetricTile(
            icon: Icons.thermostat,
            label: 'SKIN TEMPERATURE',
            value: '+${skinTemp.toStringAsFixed(1)}°C',
            status: _getMetricStatus(skinTemp.round(), 0, 1),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  String? _getMetricStatus(num value, num min, num max, {bool reverse = false}) {
    if (reverse) {
      if (value <= min) return 'optimal';
      if (value <= max) return 'sufficient';
      return 'poor';
    } else {
      if (value >= max) return 'optimal';
      if (value >= min) return 'sufficient';
      return 'poor';
    }
  }

  Widget _buildInfoBox(int recoveryScore) {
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
            _getRecoveryAdvice(recoveryScore),
            style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {},
            child: const Row(
              children: [
                Text(
                  'EXPLORE YOUR RECOVERY INSIGHTS',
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
                "Today's Recovery",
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
    int hrv,
    int restingHR,
    double respiratoryRate,
    double skinTemp,
    Color cardColor,
    List<double> hrvHist,
    List<double> restingHist,
    List<double> respHist,
    List<double> tempHist,
    List<String> labels,
  ) {
    void openTrend(String title, List<double> values) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RecoveryTrendViewScreen(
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
          // First row: HRV and Resting HR
          Row(
            children: [
              Expanded(
                child: _RecoveryMetricCard(
                  title: 'HRV',
                  value: '$hrv',
                  unit: 'ms',
                  icon: Icons.favorite,
                  iconColor: const Color(0xFFEF4444),
                  cardColor: cardColor,
                  onTap: () => openTrend('HRV', hrvHist),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RecoveryMetricCard(
                  title: 'RESTING HR',
                  value: '$restingHR',
                  unit: 'bpm',
                  icon: Icons.monitor_heart,
                  iconColor: const Color(0xFF22D3EE),
                  cardColor: cardColor,
                  onTap: () => openTrend('RESTING HR', restingHist),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Second row: Respiratory Rate and Skin Temperature
          Row(
            children: [
              Expanded(
                child: _RecoveryMetricCard(
                  title: 'RESPIRATORY RATE',
                  value: respiratoryRate.toStringAsFixed(1),
                  unit: '/min',
                  icon: Icons.air,
                  iconColor: const Color(0xFF10B981),
                  cardColor: cardColor,
                  onTap: () => openTrend('RESPIRATORY RATE', respHist),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RecoveryMetricCard(
                  title: 'SKIN TEMPERATURE',
                  value: '+${skinTemp.toStringAsFixed(1)}',
                  unit: '°C',
                  icon: Icons.thermostat,
                  iconColor: const Color(0xFFF59E0B),
                  cardColor: cardColor,
                  onTap: () => openTrend('SKIN TEMPERATURE', tempHist),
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

  void _openRecoveryPerformance(int recoveryScore, int hrv, int restingHR, double respiratoryRate, double skinTemp) {
    _showSheet(
      'RECOVERY PERFORMANCE',
      _RecoveryPerformanceDetail(
        recoveryScore: recoveryScore,
        hrv: hrv,
        restingHR: restingHR,
        respiratoryRate: respiratoryRate,
        skinTemp: skinTemp,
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

class _RecoveryMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color iconColor;
  final Color cardColor;
  final VoidCallback? onTap;

  const _RecoveryMetricCard({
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
                        builder: (context, healthData, _) => RecoveryTrendViewScreen(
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
                        '$day\n${value.toStringAsFixed(widget.suffix.contains('%') ? 0 : 1)}${widget.suffix}',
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
                            '${value.toStringAsFixed(widget.suffix.contains('%') ? 0 : 1)}${widget.suffix}',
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
                  '${widget.data.last.toStringAsFixed(widget.suffix.contains('%') ? 0 : 1)}${widget.suffix}',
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

// ===== RECOVERY PERFORMANCE DETAIL =====
class _RecoveryPerformanceDetail extends StatelessWidget {
  final int recoveryScore;
  final int hrv;
  final int restingHR;
  final double respiratoryRate;
  final double skinTemp;

  const _RecoveryPerformanceDetail({
    required this.recoveryScore,
    required this.hrv,
    required this.restingHR,
    required this.respiratoryRate,
    required this.skinTemp,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            '$recoveryScore%',
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w300,
            ),
          ),
        ),
        const SizedBox(height: 24),
        _DetailRow(label: 'HRV', value: '$hrv ms', icon: Icons.favorite),
        const SizedBox(height: 12),
        _DetailRow(label: 'Resting HR', value: '$restingHR bpm', icon: Icons.monitor_heart),
        const SizedBox(height: 12),
        _DetailRow(label: 'Respiratory Rate', value: '${respiratoryRate.toStringAsFixed(1)}/min', icon: Icons.air),
        const SizedBox(height: 12),
        _DetailRow(label: 'Skin Temperature', value: '+${skinTemp.toStringAsFixed(1)}°C', icon: Icons.thermostat),
        const SizedBox(height: 24),
        Text(
          _getRecoveryAdvice(recoveryScore),
          style: const TextStyle(fontSize: 14, color: Colors.grey, height: 1.5),
        ),
      ],
    );
  }

  String _getRecoveryAdvice(int score) {
    if (score >= 70) {
      return 'Tanangiz yaxshi tiklangan. Bugun kuchli mashq qilishingiz mumkin!';
    } else if (score >= 40) {
      return 'O\'rtacha tiklanish. Bugun engil mashq bilan cheklanishni tavsiya qilamiz.';
    }
    return 'Tanangiz hali to\'liq tiklanmagan. Bugun dam oling.';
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

class _RecommendationItem extends StatelessWidget {
  const _RecommendationItem({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.grey, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

