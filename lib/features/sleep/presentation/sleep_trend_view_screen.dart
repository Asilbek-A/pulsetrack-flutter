import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math' as math;
import '../../../core/providers/health_data_provider.dart';
import '../../../core/models/health_data.dart';
import 'package:provider/provider.dart';

/// Trend View Screen - shows detailed trend analysis for sleep metrics
class SleepTrendViewScreen extends StatefulWidget {
  final String metricTitle;
  final String metricType; // 'hours_vs_needed', 'consistency', 'efficiency', 'stress'
  final List<SleepSession> sessions;
  
  const SleepTrendViewScreen({
    super.key,
    required this.metricTitle,
    required this.metricType,
    required this.sessions,
  });

  @override
  State<SleepTrendViewScreen> createState() => _SleepTrendViewScreenState();
}

class _SleepTrendViewScreenState extends State<SleepTrendViewScreen> {
  String _selectedPeriod = 'W'; // W, M, 6M
  int _currentWeekOffset = 0; // For week navigation
  int _currentMonthOffset = 0; // For month navigation
  int _current6MonthOffset = 0; // For 6-month navigation
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dropdown selector
            _buildMetricSelector(),
            const SizedBox(height: 24),
            
            // Average section
            _buildAverageSection(),
            const SizedBox(height: 24),
            
            // Period selector and date range
            _buildPeriodSelector(),
            const SizedBox(height: 24),
            
            // Description
            _buildDescription(),
            const SizedBox(height: 24),
            
            // Chart
            _buildChart(),
            const SizedBox(height: 32),
            
            // Breakdown section
            _buildBreakdownSection(),
            const SizedBox(height: 24),
            
            // What is...? section
            _buildWhatIsSection(),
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
    // Get icon based on metric type - same as in sleep_detail_screen
    IconData icon;
    switch (widget.metricType) {
      case 'hours_vs_needed':
        icon = Icons.nightlight_round_outlined;
        break;
      case 'consistency':
        icon = Icons.sync;
        break;
      case 'efficiency':
        icon = Icons.bar_chart_rounded;
        break;
      case 'stress':
        icon = Icons.psychology_outlined;
        break;
      default:
        icon = Icons.access_time;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1A1A1A), width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.metricTitle,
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
              '${average.toStringAsFixed(0)}%',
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
        color: const Color(0xFF1A1A1A),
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
    
    String description = '';
    switch (widget.metricType) {
      case 'hours_vs_needed':
        description = 'Your average Hours vs. Needed $periodText was ${_calculateAverage().toStringAsFixed(0)}%. Wear your WHOOP to bed each night to track how this changes over time.';
        break;
      case 'consistency':
        description = 'Your average Sleep Consistency $periodText was ${_calculateAverage().toStringAsFixed(0)}%. Consistency measures how similar your bed and wake times are.';
        break;
      case 'efficiency':
        description = 'Your average Sleep Efficiency $periodText was ${_calculateAverage().toStringAsFixed(0)}%. Efficiency measures how much time you spent asleep vs. in bed.';
        break;
      case 'stress':
        description = 'Your average Sleep Stress $periodText was ${_calculateAverage().toStringAsFixed(0)}%. Lower stress indicates better sleep quality.';
        break;
    }
    
    return Text(
      description,
      style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.5),
    );
  }

  Widget _buildChart() {
    final chartData = _getChartData();
    final dayLabels = _getDayLabels();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                minY: 0,
                maxY: 100,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: 25,
                      getTitlesWidget: (val, _) => Text(
                        '${val.toInt()}%',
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
                        if (index >= 0 && index < dayLabels.length && dayLabels[index].isNotEmpty) {
                          // For Month view, show every 5th day to avoid overcrowding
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
                          // For Week and 6M, show all labels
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
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barGroups: chartData.asMap().entries.map((e) {
                  final barWidth = _selectedPeriod == 'W' ? 20.0 : (_selectedPeriod == 'M' ? 8.0 : 30.0);
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value > 0 ? e.value : 0.1, // Show small bar even if 0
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
        ],
      ),
    );
  }

  Widget _buildBreakdownSection() {
    final breakdown = _calculateBreakdown();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.metricTitle.toUpperCase()} BREAKDOWN (DAYS)',
          style: const TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF10141A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // Horizontal bar
              SizedBox(
                height: 40,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final total = (breakdown['optimal'] ?? 0) + 
                                 (breakdown['sufficient'] ?? 0) + 
                                 (breakdown['poor'] ?? 0);
                    
                    if (total == 0) {
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade800,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }
                    
                    final optimalWidth = constraints.maxWidth * (breakdown['optimal']! / total);
                    final sufficientWidth = constraints.maxWidth * (breakdown['sufficient']! / total);
                    final poorWidth = constraints.maxWidth * (breakdown['poor']! / total);
                    
                    return Row(
                      children: [
                        if (optimalWidth > 0)
                          Container(
                            width: optimalWidth,
                            decoration: const BoxDecoration(
                              color: Color(0xFF2ECC71),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(4),
                                bottomLeft: Radius.circular(4),
                              ),
                            ),
                          ),
                        if (sufficientWidth > 0)
                          Container(
                            width: sufficientWidth,
                            color: Colors.grey.shade700,
                          ),
                        if (poorWidth > 0)
                          Container(
                            width: poorWidth,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF5A623),
                              borderRadius: BorderRadius.only(
                                topRight: Radius.circular(4),
                                bottomRight: Radius.circular(4),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              // Legend
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildLegendItem(const Color(0xFF2ECC71), '${breakdown['optimal'] ?? 0}x OPTIMAL (>85%)'),
                  _buildLegendItem(Colors.grey.shade700, '${breakdown['sufficient'] ?? 0}x SUFFICIENT (70-85%)'),
                  _buildLegendItem(const Color(0xFFF5A623), '${breakdown['poor'] ?? 0}x POOR (<70%)'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
        ),
      ],
    );
  }

  Widget _buildWhatIsSection() {
    String question = '';
    String answer = '';
    
    switch (widget.metricType) {
      case 'hours_vs_needed':
        question = 'What is Sleep Hours vs. Need?';
        answer = 'Hours vs. Need compares how much sleep you got to how much you needed based on your recent strain and recovery. Getting enough sleep is crucial for recovery and performance.';
        break;
      case 'consistency':
        question = 'What is Sleep Consistency?';
        answer = 'Sleep Consistency measures how similar your bed and wake times are over a rolling 4-day period. Consistent sleep schedules improve sleep quality.';
        break;
      case 'efficiency':
        question = 'What is Sleep Efficiency?';
        answer = 'Sleep Efficiency is the percentage of time you spent asleep vs. time in bed. Higher efficiency means less time awake during the night.';
        break;
      case 'stress':
        question = 'What is Sleep Stress?';
        answer = 'Sleep Stress measures your stress level during sleep based on heart rate and HRV. Lower stress indicates better sleep quality and recovery.';
        break;
    }
    
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF10141A),
            title: Text(
              question,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            content: Text(
              answer,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      },
      child: Text(
        question,
        style: const TextStyle(
          fontSize: 13,
          color: Color(0xFF00D4FF),
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  // Helper methods
  double _calculateAverage() {
    final data = _getChartData();
    if (data.isEmpty) return 0.0;
    return data.reduce((a, b) => a + b) / data.length;
  }

  List<double> _getChartData() {
    final sessions = _getFilteredSessions();
    final now = DateTime.now();
    
    int dataPoints;
    if (_selectedPeriod == 'W') {
      dataPoints = 7; // 7 days
    } else if (_selectedPeriod == 'M') {
      dataPoints = 30; // 30 days
    } else {
      dataPoints = 6; // 6 months (monthly averages)
    }
    
    final data = List<double>.filled(dataPoints, 0.0);
    
    if (_selectedPeriod == 'W') {
      // Weekly: 7 days
      for (int i = 0; i < 7; i++) {
        final date = now.subtract(Duration(days: 6 - i - (_currentWeekOffset * 7)));
        final sessionDate = DateTime(date.year, date.month, date.day);
        
        SleepSession? session;
        try {
          session = sessions.firstWhere(
            (s) {
              final sDate = DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day);
              return sDate.isAtSameMomentAs(sessionDate);
            },
          );
        } catch (e) {
          session = null;
        }
        
        if (session != null) {
          data[i] = _calculateMetricValue(session, sessions);
        }
      }
    } else if (_selectedPeriod == 'M') {
      // Monthly: 30 days
      for (int i = 0; i < 30; i++) {
        final date = now.subtract(Duration(days: 29 - i + (_currentMonthOffset * 30)));
        final sessionDate = DateTime(date.year, date.month, date.day);
        
        SleepSession? session;
        try {
          session = sessions.firstWhere(
            (s) {
              final sDate = DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day);
              return sDate.isAtSameMomentAs(sessionDate);
            },
          );
        } catch (e) {
          session = null;
        }
        
        if (session != null) {
          data[i] = _calculateMetricValue(session, sessions);
        }
      }
    } else {
      // 6 Months: Monthly averages
      for (int i = 0; i < 6; i++) {
        final monthStart = DateTime(now.year, now.month - (5 - i) - (_current6MonthOffset * 6), 1);
        final monthEnd = DateTime(now.year, now.month - (5 - i) - (_current6MonthOffset * 6) + 1, 0);
        
        final monthSessions = sessions.where((s) {
          final sDate = DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day);
          return sDate.isAfter(monthStart.subtract(const Duration(days: 1))) &&
                 sDate.isBefore(monthEnd.add(const Duration(days: 1)));
        }).toList();
        
        if (monthSessions.isNotEmpty) {
          double sum = 0;
          for (var session in monthSessions) {
            sum += _calculateMetricValue(session, sessions);
          }
          data[i] = sum / monthSessions.length;
        }
      }
    }
    
    return data;
  }

  double _calculateMetricValue(SleepSession session, List<SleepSession> allSessions) {
    switch (widget.metricType) {
      case 'hours_vs_needed':
        final hoursSlept = session.duration.inMinutes / 60.0;
        final hoursNeeded = 8.5; // Can be personalized
        return hoursNeeded > 0 ? (hoursSlept / hoursNeeded * 100) : 0.0;
      case 'consistency':
        return _calculateSessionConsistency(session, allSessions);
      case 'efficiency':
        return session.efficiency.toDouble();
      case 'stress':
        return _calculateSessionStress(session);
      default:
        return 0.0;
    }
  }

  double _calculateSessionConsistency(SleepSession session, List<SleepSession> allSessions) {
    // Find sessions within 4 days before this session
    final sessionDate = DateTime(session.bedTime.year, session.bedTime.month, session.bedTime.day);
    final fourDaysAgo = sessionDate.subtract(const Duration(days: 4));
    
    final recentSessions = allSessions.where((s) {
      final sDate = DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day);
      return sDate.isAfter(fourDaysAgo) && sDate.isBefore(sessionDate.add(const Duration(days: 1)));
    }).toList();
    
    if (recentSessions.length < 2) return 85.0; // Default
    
    final bedTimeMinutes = recentSessions.map((s) => s.bedTime.hour * 60 + s.bedTime.minute).toList();
    final wakeTimeMinutes = recentSessions.map((s) => s.wakeTime.hour * 60 + s.wakeTime.minute).toList();
    
    final avgBedTime = bedTimeMinutes.reduce((a, b) => a + b) / bedTimeMinutes.length;
    final avgWakeTime = wakeTimeMinutes.reduce((a, b) => a + b) / wakeTimeMinutes.length;
    
    final bedTimeVariance = bedTimeMinutes.map((t) => (t - avgBedTime) * (t - avgBedTime)).reduce((a, b) => a + b) / bedTimeMinutes.length;
    final wakeTimeVariance = wakeTimeMinutes.map((t) => (t - avgWakeTime) * (t - avgWakeTime)).reduce((a, b) => a + b) / wakeTimeMinutes.length;
    
    final bedTimeStdDev = math.sqrt(bedTimeVariance);
    final wakeTimeStdDev = math.sqrt(wakeTimeVariance);
    
    final bedConsistency = math.max(0, 100 - (bedTimeStdDev / 120 * 100));
    final wakeConsistency = math.max(0, 100 - (wakeTimeStdDev / 120 * 100));
    
    return ((bedConsistency + wakeConsistency) / 2);
  }

  double _calculateSessionStress(SleepSession session) {
    // Simplified stress calculation based on sleep quality
    // Lower efficiency and more wake events = higher stress
    final efficiencyFactor = (100 - session.efficiency) / 100; // 0-1
    final wakeEventsFactor = (session.wakeEvents / 20).clamp(0.0, 1.0); // Normalize to 0-1
    
    // Stress score: 0-100 (lower is better)
    final stress = ((efficiencyFactor * 40) + (wakeEventsFactor * 60)).clamp(0.0, 100.0);
    return stress;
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

  List<SleepSession> _getFilteredSessions() {
    final now = DateTime.now();
    DateTime startDate;
    DateTime endDate;
    
    if (_selectedPeriod == 'W') {
      startDate = now.subtract(Duration(days: 6 + (_currentWeekOffset * 7)));
      endDate = now.subtract(Duration(days: _currentWeekOffset * 7));
    } else if (_selectedPeriod == 'M') {
      startDate = now.subtract(Duration(days: 29 + (_currentMonthOffset * 30)));
      endDate = now.subtract(Duration(days: _currentMonthOffset * 30));
    } else {
      // 6 Months: Get last 6 months
      startDate = DateTime(now.year, now.month - 6 - (_current6MonthOffset * 6), 1);
      endDate = DateTime(now.year, now.month - (_current6MonthOffset * 6), now.day);
    }
    
    return widget.sessions.where((s) {
      final sessionDate = DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day);
      return sessionDate.isAfter(startDate.subtract(const Duration(days: 1))) &&
             sessionDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();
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

  Map<String, int> _calculateBreakdown() {
    final data = _getChartData();
    
    int optimal = 0;
    int sufficient = 0;
    int poor = 0;
    
    for (var value in data) {
      if (value > 0) { // Only count days with data
        if (value >= 85) {
          optimal++;
        } else if (value >= 70) {
          sufficient++;
        } else {
          poor++;
        }
      }
    }
    
    // Ensure at least some values for visual representation
    final total = optimal + sufficient + poor;
    if (total == 0) {
      return {'optimal': 0, 'sufficient': 0, 'poor': 0};
    }
    
    return {
      'optimal': optimal,
      'sufficient': sufficient,
      'poor': poor,
    };
  }
}

