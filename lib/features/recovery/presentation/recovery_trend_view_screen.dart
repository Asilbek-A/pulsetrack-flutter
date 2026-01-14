import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/services/health_metrics_service.dart';
class RecoveryTrendViewScreen extends StatefulWidget {
  final String metricTitle;
  final List<double> values;
  final List<String> labels;

  const RecoveryTrendViewScreen({
    super.key,
    required this.metricTitle,
    required this.values,
    required this.labels,
  });

  @override
  State<RecoveryTrendViewScreen> createState() => _RecoveryTrendViewScreenState();
}

class _RecoveryTrendViewScreenState extends State<RecoveryTrendViewScreen> {
  String _selectedPeriod = 'W'; // W, M, 6M
  int _currentWeekOffset = 0;
  int _currentMonthOffset = 0;
  int _current6MonthOffset = 0;
  final HealthMetricsService _metricsService = HealthMetricsService();

  List<double>? _sixMonthValues;
  bool _sixMonthRequested = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMetricSelector(),
            const SizedBox(height: 24),
            _buildAverageSection(),
            const SizedBox(height: 24),
            _buildPeriodSelector(),
            const SizedBox(height: 24),
            _buildDescription(),
            const SizedBox(height: 24),
            _buildChart(),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'TREND VIEW',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1.5),
      ),
      centerTitle: true,
    );
  }

  Widget _buildMetricSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1C2129), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.access_time, color: Colors.grey, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.metricTitle.toUpperCase(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          const Icon(Icons.keyboard_arrow_down, color: Colors.grey, size: 20),
        ],
      ),
    );
  }

  Widget _buildAverageSection() {
    final average = _calculateAverage();
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AVERAGE',
              style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1),
            ),
            const SizedBox(height: 8),
            Text(
              '${average.toStringAsFixed(1)}${_unit()}',
              style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w300),
            ),
          ],
        ),
        _buildPeriodSegments(),
      ],
    );
  }

  Widget _buildPeriodSegments() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C2129),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildPeriodSegment('W', _selectedPeriod == 'W'),
          _buildPeriodSegment('M', _selectedPeriod == 'M'),
          _buildPeriodSegment('6M', _selectedPeriod == '6M'),
        ],
      ),
    );
  }

  Widget _buildPeriodSegment(String label, bool isSelected) {
    return GestureDetector(
      onTap: () => setState(() => _selectedPeriod = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF5B9BD5) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade400,
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodSelector() {
    final dateRange = _getDateRange();
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.grey),
          onPressed: () {
            setState(() {
              if (_selectedPeriod == 'W') {
                _currentWeekOffset--;
              } else if (_selectedPeriod == 'M') {
                _currentMonthOffset--;
              } else {
                _current6MonthOffset--;
              }
            });
          },
        ),
        Text(
          dateRange,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right, color: Colors.grey),
          onPressed: () {
            setState(() {
              if (_selectedPeriod == 'W') {
                _currentWeekOffset++;
              } else if (_selectedPeriod == 'M') {
                _currentMonthOffset++;
              } else {
                _current6MonthOffset++;
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildDescription() {
    String periodText = '';
    if (_selectedPeriod == 'W') {
      periodText = 'this week';
    } else if (_selectedPeriod == 'M') {
      periodText = 'this month';
    } else {
      periodText = 'the last 6 months';
    }
    
    String description = 'Your average ${widget.metricTitle} $periodText was ${_calculateAverage().toStringAsFixed(1)}${_unit()}.';
    
    return Text(
      description,
      style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.5),
    );
  }

  Widget _buildChart() {
    final chartData = _getChartData();
    final dayLabels = _getDayLabels();
    final maxData = chartData.isNotEmpty ? chartData.reduce((a, b) => a > b ? a : b) : 0.0;
    // Avoid 0 or negative maxY which breaks fl_chart intervals
    final maxY = (maxData * 1.2).clamp(1.0, double.infinity);
    final interval = (maxY / 4).clamp(1.0, double.infinity);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox(
        height: 200,
        child: _useLineChart()
            ? LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1C2129), strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        interval: interval,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}${_unit()}',
                          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                        ),
                      ),
                    ),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (val, _) {
                          final index = val.toInt();
                          if (index >= 0 && index < dayLabels.length) {
                            // For Month view, show every 5th day
                            if (_selectedPeriod == 'M') {
                              if (index % 5 == 0 || index == dayLabels.length - 1) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    dayLabels[index],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                dayLabels[index],
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: chartData.asMap().entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: const Color(0xFF5B9BD5),
                      barWidth: 2,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: const Color(0xFF5B9BD5).withOpacity(0.12),
                      ),
                    ),
                  ],
                ),
              )
            : BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  minY: 0,
                  maxY: maxY,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        interval: maxY / 4,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}${_unit()}',
                          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                        ),
                      ),
                    ),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (val, _) {
                          final index = val.toInt();
                          if (index >= 0 && index < dayLabels.length) {
                            if (_selectedPeriod == 'M') {
                              if (index % 5 == 0 || index == dayLabels.length - 1) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    dayLabels[index],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                dayLabels[index],
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1C2129), strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: chartData.asMap().entries.map((e) {
                    final barWidth = _selectedPeriod == 'W' ? 20.0 : (_selectedPeriod == 'M' ? 8.0 : 30.0);
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value > 0 ? e.value : 0.1,
                          color: const Color(0xFF5B9BD5),
                          width: barWidth,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
      ),
    );
  }

  // Helper methods
  String _unit() {
    final title = widget.metricTitle.toLowerCase();
    if (title.contains('%')) return '%';
    if (title.contains('hrv')) return 'ms';
    if (title.contains('resting') || title.contains('hr')) return 'bpm';
    if (title.contains('resp')) return '/min';
    if (title.contains('temp')) return '°C';
    return '';
  }

  bool _useLineChart() {
    final title = widget.metricTitle.toLowerCase();
    return title.contains('hr') || title.contains('rate') || title.contains('temp');
  }

  double _calculateAverage() {
    final data = _getChartData();
    if (data.isEmpty) return 0.0;
    final nonZero = data.where((v) => v > 0).toList();
    if (nonZero.isEmpty) return 0.0;
    return nonZero.reduce((a, b) => a + b) / nonZero.length;
  }

  List<double> _getChartData() {
    if (_selectedPeriod == 'W') {
      // Weekly: 7 days
      if (widget.values.length >= 7) {
        return widget.values.sublist(widget.values.length - 7);
      }
      return List<double>.filled(7, 0.0);
    } else if (_selectedPeriod == 'M') {
      // Monthly: 30 days - use real data only, fill with 0 if not available
      if (widget.values.length >= 30) {
        return widget.values.sublist(widget.values.length - 30);
      }
      return List<double>.filled(30, 0.0);
    } else {
      // 6 Months: real monthly averages from backend; fallback to last values
      if (_sixMonthValues != null) {
        return _sixMonthValues!;
      }
      if (!_sixMonthRequested) {
        _sixMonthRequested = true;
        _loadSixMonthHistory();
      }
      if (widget.values.length >= 6) {
        return widget.values.sublist(widget.values.length - 6);
      }
      return List<double>.filled(6, 0.0);
    }
  }

  List<String> _getDayLabels() {
    final now = DateTime.now();
    
    if (_selectedPeriod == 'W') {
      // Weekly: Show only day names (Mon, Tue, Wed, etc.)
      return List.generate(7, (i) {
        final date = now.subtract(Duration(days: 6 - i - (_currentWeekOffset * 7)));
        final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return dayNames[date.weekday - 1];
      });
    } else if (_selectedPeriod == 'M') {
      // Monthly: Show all dates (1-30)
      return List.generate(30, (i) {
        final date = now.subtract(Duration(days: 29 - i + (_currentMonthOffset * 30)));
        return '${date.day}';
      });
    } else {
      // 6 Months: Show month names
      final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return List.generate(6, (i) {
        final monthIndex = (now.month - (5 - i) - (_current6MonthOffset * 6) - 1) % 12;
        final adjustedMonthIndex = monthIndex < 0 ? monthIndex + 12 : monthIndex;
        return monthNames[adjustedMonthIndex];
      });
    }
  }

  String _getDateRange() {
    final now = DateTime.now();
    final monthNames = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    
    if (_selectedPeriod == 'W') {
      final startDate = now.subtract(Duration(days: 6 + (_currentWeekOffset * 7)));
      final endDate = now.subtract(Duration(days: _currentWeekOffset * 7));
      return '${monthNames[startDate.month - 1]} ${startDate.day} - ${monthNames[endDate.month - 1]} ${endDate.day}, ${endDate.year.toString().substring(2)}';
    } else if (_selectedPeriod == 'M') {
      final monthDate = DateTime(now.year, now.month - _currentMonthOffset, 1);
      return '${monthNames[monthDate.month - 1]} ${monthDate.year}';
    } else {
      final startMonth = DateTime(now.year, now.month - 6 - (_current6MonthOffset * 6), 1);
      final endMonth = DateTime(now.year, now.month - (_current6MonthOffset * 6), 1);
      return '${monthNames[startMonth.month - 1]} ${startMonth.year} - ${monthNames[endMonth.month - 1]} ${endMonth.year}';
    }
  }

  Future<void> _loadSixMonthHistory() async {
    try {
      final now = DateTime.now();
      // Start from 5 months ago, first day of that month
      final start = DateTime(now.year, now.month - 5, 1);

      final raw = await _metricsService.getMetrics(
        metricType: 'daily_summary',
        startDate: start,
        endDate: now,
        limit: 31 * 6,
      );

      // 6 month buckets: index 0 = oldest, 5 = latest
      final monthBuckets = List.generate(6, (i) => <double>[]);

      for (final item in raw) {
        try {
          final map = item as Map<String, dynamic>;
          final ts = DateTime.parse(map['timestamp'] as String);
          final meta = (map['metadata'] ?? {}) as Map<String, dynamic>;

          // Decide which value to use based on metric title
          final title = widget.metricTitle.toLowerCase();
          double v = 0;
          if (title.contains('recovery')) {
            v = (meta['recoveryScore'] ?? map['value'] ?? 0).toDouble();
          } else if (title.contains('strain')) {
            v = (meta['strainScore'] ?? 0.0).toDouble();
          } else if (title.contains('sleep')) {
            v = (meta['sleepScore'] ?? 0).toDouble();
          } else if (title.contains('hrv')) {
            v = (meta['avgHRV'] ?? 0.0).toDouble();
          } else if (title.contains('steps')) {
            v = (meta['steps'] ?? 0).toDouble();
          } else if (title.contains('calories')) {
            v = (meta['calories'] ?? 0.0).toDouble();
          } else {
            v = (map['value'] ?? 0).toDouble();
          }

          // How many months between this point and now
          final monthDiff = (now.year - ts.year) * 12 + now.month - ts.month;
          final bucketIndex = 5 - monthDiff;
          if (bucketIndex >= 0 && bucketIndex < 6) {
            monthBuckets[bucketIndex].add(v);
          }
        } catch (_) {
          // Skip invalid items
        }
      }

      final agg = monthBuckets.map((bucket) {
        if (bucket.isEmpty) return 0.0;
        return bucket.reduce((a, b) => a + b) / bucket.length;
      }).toList();

      if (mounted) {
        setState(() {
          _sixMonthValues = agg;
        });
      }
    } catch (_) {
      // If backend unavailable or parsing fails, fallbacks will be used
    }
  }
}
