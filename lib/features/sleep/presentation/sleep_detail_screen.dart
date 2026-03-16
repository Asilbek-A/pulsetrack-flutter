import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../../../core/providers/health_data_provider.dart';
import '../../../core/services/health_metrics_service.dart';
import '../../../core/models/health_data.dart';
import 'sleep_trend_view_screen.dart';

class SleepDetailScreen extends StatefulWidget {
  const SleepDetailScreen({super.key});

  @override
  State<SleepDetailScreen> createState() => _SleepDetailScreenState();
}

class _SleepDetailScreenState extends State<SleepDetailScreen> {
  // Day labels for weekly charts
  final List<String> dayLabels = _generateDayLabels();
  
  static List<String> _generateDayLabels() {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final dayName = dayNames[date.weekday - 1];
      return '$dayName\n${date.day}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthDataProvider>(
      builder: (context, healthData, child) {
        // Get latest sleep session or use defaults
        final sleepSession = healthData.lastSleepSession;
        final dailySummary = healthData.lastDailySummary;
        
        // Sleep data
        final sleepPerformance = sleepSession?.sleepPerformance ?? 0;
        final hoursOfSleep = sleepSession != null 
            ? sleepSession.duration.inMinutes / 60.0 
            : 0.0;
        final sleepNeeded = healthData.userProfilee.sleepNeedHours; // From user profile
        final healthyMinimum = sleepNeeded - 0.5;
        final recentStrainAdd = (dailySummary?.strainScore ?? 0) * 0.01;
        
        final sleepEfficiency = sleepSession?.efficiency ?? 0;
        final totalDur = hoursOfSleep;
        final awakeHours = totalDur * (sleepSession?.awakePercentage ?? 5) / 100;
        final asleepHours = totalDur - awakeHours;
        final wakeEvents = sleepSession?.wakeEvents ?? 0;
        
        final sleepStress = healthData.currentStressLevel;
        
        // Calculate stress hours from sleep stages and HR data
        double highStressHours = 0.0;
        double mediumStressHours = 0.0;
        double lowStressHours = 0.0;
        
        if (sleepSession != null && healthData.hrHistory.isNotEmpty) {
          final sleepHR = healthData.hrHistory.where((r) => 
            r.timestamp.isAfter(sleepSession.bedTime.subtract(const Duration(minutes: 30))) &&
            r.timestamp.isBefore(sleepSession.wakeTime.add(const Duration(minutes: 30)))
          ).toList();
          
          if (sleepHR.isNotEmpty) {
            final restingHR = healthData.userProfilee.restingHR;
            final avgHR = sleepHR.map((r) => r.bpm).reduce((a, b) => a + b) / sleepHR.length;
            
            // Calculate stress based on HR elevation and HRV
            for (var hr in sleepHR) {
              final hrElevation = (hr.bpm - restingHR) / restingHR;
              final minutes = 1.0; // Each reading represents ~1 minute
              
              if (hrElevation > 0.3 || hr.bpm > avgHR + 15) {
                highStressHours += minutes / 60.0;
              } else if (hrElevation > 0.15 || hr.bpm > avgHR + 8) {
                mediumStressHours += minutes / 60.0;
              } else {
                lowStressHours += minutes / 60.0;
              }
            }
          } else {
            // Fallback: distribute based on stress level
            if (sleepStress > 70) {
              highStressHours = hoursOfSleep * 0.3;
              mediumStressHours = hoursOfSleep * 0.4;
              lowStressHours = hoursOfSleep * 0.3;
            } else if (sleepStress > 40) {
              highStressHours = hoursOfSleep * 0.1;
              mediumStressHours = hoursOfSleep * 0.3;
              lowStressHours = hoursOfSleep * 0.6;
            } else {
              highStressHours = 0.0;
              mediumStressHours = hoursOfSleep * 0.1;
              lowStressHours = hoursOfSleep * 0.9;
            }
          }
        } else {
          // No data available — keep all stress values at 0
          highStressHours = 0.0;
          mediumStressHours = 0.0;
          lowStressHours = 0.0;
        }
        
        final awakePct = sleepSession?.awakePercentage ?? 0;
        final lightPct = sleepSession?.lightPercentage ?? 0;
        final deepPct = sleepSession?.deepPercentage ?? 0;
        final remPct = sleepSession?.remPercentage ?? 0;
        
        final awakeDur = totalDur * awakePct / 100;
        final lightDur = totalDur * lightPct / 100;
        final deepDur = totalDur * deepPct / 100;
        final remDur = totalDur * remPct / 100;
        final restorativeSleep = deepDur + remDur;
        
        final bedTime = sleepSession != null
            ? '${sleepSession.startTime.hour.toString().padLeft(2, '0')}:${sleepSession.startTime.minute.toString().padLeft(2, '0')}'
            : '--:--';
        final wakeUpTime = sleepSession != null
            ? '${sleepSession.endTime.hour.toString().padLeft(2, '0')}:${sleepSession.endTime.minute.toString().padLeft(2, '0')}'
            : '--:--';
        
        // Weekly data (last 7 days) - sorted by date
        final weekSessions = healthData.weeklySleepSessions;
        final now = DateTime.now();
        
        // Create a map of sessions by date for easy lookup
        final sessionsByDate = <DateTime, SleepSession>{};
        for (var session in weekSessions) {
          final date = DateTime(session.bedTime.year, session.bedTime.month, session.bedTime.day);
          sessionsByDate[date] = session;
        }
        
        // Generate data for each of the last 7 days
        final weekPerf = List.generate(7, (i) {
          final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
          final session = sessionsByDate[date];
          return session?.sleepPerformance ?? 0;
        });
        
        final weekHoursSlept = List.generate(7, (i) {
          final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
          final session = sessionsByDate[date];
          return session != null ? session.duration.inMinutes / 60.0 : 0.0;
        });
        
        final weekHoursNeeded = List.generate(7, (_) => sleepNeeded);
        
        final weekDeep = List.generate(7, (i) {
          final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
          final session = sessionsByDate[date];
          return session != null 
              ? (session.duration.inMinutes / 60.0) * session.deepPercentage / 100 
              : 0.0;
        });
        
        final weekRem = List.generate(7, (i) {
          final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
          final session = sessionsByDate[date];
          return session != null 
              ? (session.duration.inMinutes / 60.0) * session.remPercentage / 100 
              : 0.0;
        });
        
        final weekDebt = List.generate(7, (i) {
          final slept = weekHoursSlept[i];
          final needed = weekHoursNeeded[i];
          return slept < needed ? needed - slept : 0.0;
        });
        
        final weekEfficiency = List.generate(7, (i) {
          final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
          final session = sessionsByDate[date];
          return session?.efficiency ?? 0;
        });

        return Scaffold(
          backgroundColor: const Color(0xFF000000),
          appBar: _buildAppBar(),
          body: sleepSession == null
              ? _buildNoDataView()
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () => _openSleepPerformance(
                          sleepPerformance,
                          hoursOfSleep,
                          sleepNeeded,
                          sleepEfficiency,
                          sleepStress,
                          restorativeSleep,
                          deepDur,
                          remDur,
                        ),
                        child: _SleepPerformanceRing(score: sleepPerformance),
                      ),
                  _buildKeyMetricsGrid(
                    context: context,
                    sessions: weekSessions,
                    hoursOfSleep: hoursOfSleep,
                    sleepNeeded: sleepNeeded,
                    sleepEfficiency: sleepEfficiency.toDouble(),
                    sleepStress: sleepStress.toDouble(),
                  ),
                      _buildInfoBox(),
                      // Sleep Coach – unlocks at 14 days (WHOOP behaviour)
                      if (healthData.isSleepCoachUnlocked)
                        _buildSleepCoachCard(
                          healthData: healthData,
                          sleepPerformance: sleepPerformance,
                          hoursOfSleep: hoursOfSleep,
                          sleepNeeded: sleepNeeded,
                          deepPct: deepPct,
                          remPct: remPct,
                          sleepEfficiency: sleepEfficiency,
                        ),
                      _buildLastNightHeader(),
                      _HoursOfSleepCard(
                        hours: hoursOfSleep,
                        bedTime: bedTime,
                        wakeTime: wakeUpTime,
                        sleepSession: sleepSession,
                      ),
                      _SleepStagesCard(
                        awakePct: awakePct,
                        lightPct: lightPct,
                        deepPct: deepPct,
                        remPct: remPct,
                        awakeDur: awakeDur,
                        lightDur: lightDur,
                        deepDur: deepDur,
                        remDur: remDur,
                        totalDur: totalDur,
                        restorativeSleep: restorativeSleep,
                      ),
                      _HoursVsNeededCard(
                        hoursSlept: hoursOfSleep,
                        hoursNeeded: sleepNeeded,
                        healthyMin: healthyMinimum,
                        strainAdd: recentStrainAdd,
                      ),
                      _SleepConsistencyCard(),
                      _SleepEfficiencyCard(
                        efficiency: sleepEfficiency,
                        asleep: asleepHours,
                        awake: awakeHours,
                        wakeEvents: wakeEvents,
                      ),
                      _SleepStressCard(
                        stressPercent: sleepStress,
                        highHours: highStressHours,
                        mediumHours: mediumStressHours,
                        lowHours: lowStressHours,
                      ),
                      _buildWeeklyTrendsHeader(),
                      _WeeklyBarChart(
                        title: 'SLEEP PERFORMANCE',
                        data: weekPerf.map((e) => e.toDouble()).toList(),
                        days: dayLabels,
                        suffix: '%',
                        maxY: 100,
                        barColor: const Color(0xFF5B9BD5),
                      ),
                      const SizedBox(height: 16),
                      _WeeklyDualPointChart(
                        title: 'HOURS VS. NEEDED (HOURS)',
                        hoursSlept: weekHoursSlept,
                        hoursNeeded: weekHoursNeeded,
                        days: dayLabels,
                      ),
                      const SizedBox(height: 16),
                      _WeeklyBarChart(
                        title: 'HOURS VS. NEEDED (%)',
                        data: List.generate(7, (i) => weekHoursNeeded[i] > 0 
                            ? (weekHoursSlept[i] / weekHoursNeeded[i] * 100) 
                            : 0),
                        days: dayLabels,
                        suffix: '%',
                        maxY: 100,
                        barColor: const Color(0xFF5B9BD5),
                      ),
                      const SizedBox(height: 16),
                      _WeeklyStackedBarChart(
                        title: 'RESTORATIVE SLEEP (HOURS)',
                        deepData: weekDeep,
                        remData: weekRem,
                        days: dayLabels,
                      ),
                      const SizedBox(height: 16),
                      _SleepConsistencyChartCard(days: dayLabels),
                      const SizedBox(height: 16),
                      _TimeInBedChart(
                        days: dayLabels,
                        weekSessions: weekSessions,
                      ),
                      const SizedBox(height: 16),
                      _WeeklyBarChart(
                        title: 'SLEEP EFFICIENCY',
                        data: weekEfficiency.map((e) => e.toDouble()).toList(),
                        days: dayLabels,
                        suffix: '%',
                        maxY: 100,
                        barColor: const Color(0xFF5B9BD5),
                      ),
                      const SizedBox(height: 16),
                      _WeeklyBarChart(
                        title: 'SLEEP DEBT',
                        data: weekDebt,
                        days: dayLabels,
                        suffix: 'h',
                        maxY: 2,
                        barColor: const Color(0xFF5B9BD5),
                      ),
                      const SizedBox(height: 16),
                      _WeeklyStressChart(
                        days: dayLabels,
                        weekHighStress: List.generate(7, (i) {
                          final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
                          final session = sessionsByDate[date];
                          if (session == null) return 0.0;
                          // Use awakePercentage as proxy for high-stress fraction
                          return (session.duration.inMinutes / 60.0) * session.awakePercentage / 100;
                        }),
                        weekMedStress: List.generate(7, (i) {
                          final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
                          final session = sessionsByDate[date];
                          if (session == null) return 0.0;
                          return (session.duration.inMinutes / 60.0) * session.lightPercentage / 100 * 0.15;
                        }),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
        );
      },
    );
  }
  
  Widget _buildSleepCoachCard({
    required HealthDataProvider healthData,
    required int sleepPerformance,
    required double hoursOfSleep,
    required double sleepNeeded,
    required int deepPct,
    required int remPct,
    required int sleepEfficiency,
  }) {
    // WHOOP-style Sleep Coach: personalised recommendation based on collected data
    final sleepDebt = (sleepNeeded - hoursOfSleep).clamp(0.0, 4.0);
    final restorativePct = deepPct + remPct;

    // Build recommendation text exactly like WHOOP
    String recommendation;
    String recommendationSub;
    Color coachColor;

    if (sleepPerformance >= 85) {
      coachColor = const Color(0xFF00D47E);
      recommendation = 'Great sleep! 😴';
      recommendationSub =
          'You got ${hoursOfSleep.toStringAsFixed(1)}h of sleep with '
          '${restorativePct}% restorative stages. Keep it up!';
    } else if (sleepPerformance >= 70) {
      coachColor = const Color(0xFFFFAA00);
      recommendation = 'Adequate sleep';
      recommendationSub = sleepDebt > 0.5
          ? 'You\'re ${sleepDebt.toStringAsFixed(1)}h short of your sleep need. '
              'Try to get to bed ${(sleepDebt * 60).round()} min earlier tonight.'
          : 'Sleep efficiency is ${sleepEfficiency}%. Limit screen time '
              'before bed to improve deep sleep.';
    } else {
      coachColor = const Color(0xFFEF4444);
      recommendation = 'Sleep debt building';
      recommendationSub = sleepDebt > 1.0
          ? 'You need ${sleepDebt.toStringAsFixed(1)}h more sleep to recover. '
              'Prioritise sleep tonight — your recovery depends on it.'
          : 'Low restorative sleep (${restorativePct}%). '
              'Avoid alcohol and caffeine after 2PM for better deep sleep.';
    }

    // Suggest target bedtime (if wakeTime is today)
    final lastSession = healthData.lastSleepSession;
    String bedtimeTip = '';
    if (lastSession != null) {
      final wakeHour = lastSession.wakeTime.hour;
      final suggestedBed =
          lastSession.wakeTime.subtract(Duration(hours: sleepNeeded.round()));
      bedtimeTip =
          'Suggested bedtime: ${suggestedBed.hour.toString().padLeft(2, '0')}:${suggestedBed.minute.toString().padLeft(2, '0')}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: coachColor.withOpacity(0.35), width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome, color: coachColor, size: 16),
                  const SizedBox(width: 8),
                  const Text(
                    'SLEEP COACH',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.6,
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 4,
                    height: 50,
                    decoration: BoxDecoration(
                      color: coachColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recommendation,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: coachColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          recommendationSub,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade400,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (bedtimeTip.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Divider(color: Color(0xFF262D37), height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.bedtime_outlined,
                        color: Colors.grey.shade500, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      bedtimeTip,
                      style: TextStyle(
                          fontSize: 13, color: Colors.grey.shade400),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoDataView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.nights_stay_outlined, size: 80, color: Colors.grey.shade700),
            const SizedBox(height: 24),
            Text(
              'NO SLEEP DATA',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Connect your fitness device and wear it during sleep to track your sleep metrics.',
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
    );
  }

  Widget _buildMetrics({
    required double hoursOfSleep,
    required double sleepNeeded,
    required int sleepEfficiency,
    required int sleepStress,
    required double healthyMinimum,
    required double recentStrainAdd,
    required double asleepHours,
    required double awakeHours,
    required int wakeEvents,
    required double highStressHours,
    required double mediumStressHours,
    required double lowStressHours,
    required List<SleepSession> weeklySessions,
  }) {
    int hvnPct = sleepNeeded > 0 ? ((hoursOfSleep / sleepNeeded) * 100).round() : 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _MetricTile(
            icon: Icons.nightlight_round_outlined,
            label: 'HOURS VS. NEEDED',
            value: '$hvnPct%',
            status: _status(hvnPct),
            onTap: () => _openHoursVsNeeded(
              hoursOfSleep, sleepNeeded, healthyMinimum, recentStrainAdd,
            ),
          ),
          _divider(),
          _MetricTile(
            icon: Icons.sync,
            label: 'SLEEP CONSISTENCY',
            value: _calculateSleepConsistency(weeklySessions),
            status: _calculateSleepConsistencyStatus(weeklySessions),
            onTap: () => _openSleepConsistency(),
          ),
          _divider(),
          _MetricTile(
            icon: Icons.bar_chart_rounded,
            label: 'SLEEP EFFICIENCY',
            value: '$sleepEfficiency%',
            status: _status(sleepEfficiency),
            onTap: () => _openSleepEfficiency(
              sleepEfficiency, asleepHours, awakeHours, wakeEvents,
            ),
          ),
          _divider(),
          _MetricTile(
            icon: Icons.psychology_outlined,
            label: 'HIGH SLEEP STRESS',
            value: '$sleepStress%',
            status: sleepStress <= 10 ? 'optimal' : 'poor',
            onTap: () => _openSleepStress(
              sleepStress, highStressHours, mediumStressHours, lowStressHours,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => const Divider(color: Color(0xFF1A1A1A), height: 1);

  String? _status(int val) {
    if (val >= 85) return 'optimal';
    if (val >= 70) return 'sufficient';
    return 'poor';
  }
  
  /// Calculate sleep consistency (4-day rolling period)
  String _calculateSleepConsistency(List<SleepSession> sessions) {
    if (sessions.length < 4) {
      return 'Calibrating';
    }
    
    // Get last 4 days
    final recentSessions = sessions.length >= 4 
        ? sessions.sublist(sessions.length - 4)
        : sessions;
    
    if (recentSessions.length < 2) {
      return 'Calibrating';
    }
    
    // Calculate bed time and wake time consistency
    final bedTimes = recentSessions.map((s) => s.bedTime).toList();
    final wakeTimes = recentSessions.map((s) => s.wakeTime).toList();
    
    // Calculate standard deviation of bed times (in minutes from midnight)
    final bedTimeMinutes = bedTimes.map((t) => t.hour * 60 + t.minute).toList();
    final wakeTimeMinutes = wakeTimes.map((t) => t.hour * 60 + t.minute).toList();
    
    final avgBedTime = bedTimeMinutes.reduce((a, b) => a + b) / bedTimeMinutes.length;
    final avgWakeTime = wakeTimeMinutes.reduce((a, b) => a + b) / wakeTimeMinutes.length;
    
    final bedTimeVariance = bedTimeMinutes.map((t) => (t - avgBedTime) * (t - avgBedTime)).reduce((a, b) => a + b) / bedTimeMinutes.length;
    final wakeTimeVariance = wakeTimeMinutes.map((t) => (t - avgWakeTime) * (t - avgWakeTime)).reduce((a, b) => a + b) / wakeTimeMinutes.length;
    
    final bedTimeStdDev = math.sqrt(bedTimeVariance);
    final wakeTimeStdDev = math.sqrt(wakeTimeVariance);
    
    // Consistency score: lower std dev = higher consistency
    // Ideal: < 30 minutes std dev = 100%, > 120 minutes = 0%
    final bedConsistency = math.max(0, 100 - (bedTimeStdDev / 120 * 100));
    final wakeConsistency = math.max(0, 100 - (wakeTimeStdDev / 120 * 100));
    
    final consistency = ((bedConsistency + wakeConsistency) / 2).round();
    
    return '$consistency%';
  }
  
  String? _calculateSleepConsistencyStatus(List<SleepSession> sessions) {
    if (sessions.length < 4) return null;
    
    final value = _calculateSleepConsistency(sessions);
    if (value == 'Calibrating') return null;
    
    final consistency = int.tryParse(value.replaceAll('%', ''));
    if (consistency == null) return null;
    
    return _status(consistency);
  }

  Widget _buildKeyMetricsGrid({
    required BuildContext context,
    required List<SleepSession> sessions,
    required double hoursOfSleep,
    required double sleepNeeded,
    required double sleepEfficiency,
    required double sleepStress,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SleepMetricCard(
                  title: 'HOURS SLEPT',
                  value: hoursOfSleep.toStringAsFixed(1),
                  unit: 'h',
                  icon: Icons.nightlight_round_outlined,
                  iconColor: const Color(0xFF5B9BD5),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SleepTrendViewScreen(
                          metricTitle: 'HOURS VS. NEEDED',
                          metricType: 'hours_vs_needed',
                          sessions: sessions,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SleepMetricCard(
                  title: 'SLEEP NEEDED',
                  value: sleepNeeded.toStringAsFixed(1),
                  unit: 'h',
                  icon: Icons.bedtime_outlined,
                  iconColor: const Color(0xFF22D3EE),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SleepTrendViewScreen(
                          metricTitle: 'HOURS VS. NEEDED',
                          metricType: 'hours_vs_needed',
                          sessions: sessions,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SleepMetricCard(
                  title: 'EFFICIENCY',
                  value: sleepEfficiency.toStringAsFixed(0),
                  unit: '%',
                  icon: Icons.speed_rounded,
                  iconColor: const Color(0xFF10B981),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SleepTrendViewScreen(
                          metricTitle: 'EFFICIENCY',
                          metricType: 'efficiency',
                          sessions: sessions,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SleepMetricCard(
                  title: 'SLEEP STRESS',
                  value: sleepStress.toStringAsFixed(0),
                  unit: '%',
                  icon: Icons.bolt_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SleepTrendViewScreen(
                          metricTitle: 'STRESS',
                          metricType: 'stress',
                          sessions: sessions,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF5B9BD5).withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sleep Performance measures your sleep duration vs. need, consistency, efficiency, and stress. Wear your WHOOP to bed to track your sleep.',
            style: TextStyle(fontSize: 14, color: Colors.white, height: 1.5),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {},
            child: const Row(
              children: [
                Text(
                  'EXPLORE YOUR SLEEP INSIGHTS',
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

  Widget _buildLastNightHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Last Night's Sleep",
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

  Widget _buildWeeklyTrendsHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        'Weekly Trends',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      ),
    );
  }

  // ===== BOTTOM SHEET OPENERS =====
  void _openHoursVsNeeded(double hoursSlept, double hoursNeeded, double healthyMin, double strainAdd) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Consumer<HealthDataProvider>(
          builder: (context, healthData, _) => SleepTrendViewScreen(
            metricTitle: 'HOURS VS. NEEDED (%)',
            metricType: 'hours_vs_needed',
            sessions: healthData.weeklySleepSessions,
          ),
        ),
      ),
    );
  }

  void _openSleepConsistency() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Consumer<HealthDataProvider>(
          builder: (context, healthData, _) => SleepTrendViewScreen(
            metricTitle: 'SLEEP CONSISTENCY',
            metricType: 'consistency',
            sessions: healthData.weeklySleepSessions,
          ),
        ),
      ),
    );
  }

  void _openSleepEfficiency(int efficiency, double asleep, double awake, int wakeEvents) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Consumer<HealthDataProvider>(
          builder: (context, healthData, _) => SleepTrendViewScreen(
            metricTitle: 'SLEEP EFFICIENCY',
            metricType: 'efficiency',
            sessions: healthData.weeklySleepSessions,
          ),
        ),
      ),
    );
  }

  void _openSleepStress(int stressPercent, double highHours, double mediumHours, double lowHours) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Consumer<HealthDataProvider>(
          builder: (context, healthData, _) => SleepTrendViewScreen(
            metricTitle: 'SLEEP STRESS',
            metricType: 'stress',
            sessions: healthData.weeklySleepSessions,
          ),
        ),
      ),
    );
  }

  void _openSleepPerformance(
    int performance,
    double hoursSlept,
    double hoursNeeded,
    int efficiency,
    int stress,
    double restorative,
    double deep,
    double rem,
  ) {
    _showSheet(
      'SLEEP PERFORMANCE',
      _SleepPerformanceDetail(
        performance: performance,
        hoursSlept: hoursSlept,
        hoursNeeded: hoursNeeded,
        efficiency: efficiency,
        stress: stress,
        restorative: restorative,
        deep: deep,
        rem: rem,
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

// ===== SLEEP PERFORMANCE RING =====
class _SleepPerformanceRing extends StatelessWidget {
  final int score;
  const _SleepPerformanceRing({required this.score});

  Color _getProgressColor() {
    if (score >= 85) return const Color(0xFF00D47E);
    if (score >= 70) return const Color(0xFF5B9BD5);
    if (score >= 50) return const Color(0xFFFFAA00);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    final color = _getProgressColor();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: SizedBox(
          width: 210,
          height: 210,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Glow behind the ring
              CustomPaint(
                painter: _SleepGlowPainter(
                  progress: score / 100,
                  color: color,
                  strokeWidth: 10,
                ),
              ),
              // Background circle (to'liq doira)
              CustomPaint(
                painter: _FullCirclePainter(
                  progress: score / 100,
                  bgColor: const Color(0xFF1A1A1A),
                  progressColor: color,
                  strokeWidth: 10,
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '$score',
                            style: const TextStyle(
                              fontSize: 54,
                              fontWeight: FontWeight.w200,
                              color: Colors.white,
                              height: 1,
                              letterSpacing: -2,
                            ),
                          ),
                          const TextSpan(
                            text: '%',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w200,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'SLEEP',
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'PERFORMANCE',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===== KEY METRIC CARD (SLEEP) =====
class _SleepMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color iconColor;
  final VoidCallback? onTap;

  const _SleepMetricCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
    required this.iconColor,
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
          border: Border.all(color: const Color(0xFF1A1F2A), width: 0.5),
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

// To'liq doira painter - WHOOP uslubida
class _FullCirclePainter extends CustomPainter {
  final double progress;
  final Color bgColor;
  final Color progressColor;
  final double strokeWidth;

  _FullCirclePainter({
    required this.progress,
    required this.bgColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth;
    
    // Background - to'liq doira
    final bgPaint = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress - starting from top, clockwise direction
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // -90 degrees (top) start, progress * 360 degrees
    const startAngle = -math.pi / 2; // Start from top
    final sweepAngle = 2 * math.pi * progress; // Full circle = 2*pi

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Subtle glow behind the sleep performance ring
class _SleepGlowPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _SleepGlowPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth;

    final glowPaint = Paint()
      ..color = color.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 12
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SleepGlowPainter old) =>
      old.progress != progress || old.color != color;
}

// ===== METRIC TILE =====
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
    return InkWell(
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
        color: active ? color : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

// ===== HOURS OF SLEEP CARD =====
class _HoursOfSleepCard extends StatelessWidget {
  final double hours;
  final String bedTime;
  final String wakeTime;
  final SleepSession? sleepSession;

  const _HoursOfSleepCard({
    required this.hours,
    required this.bedTime,
    required this.wakeTime,
    this.sleepSession,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'HOURS OF SLEEP',
      onTap: () => _showLastNightHRDetail(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _fmt(hours),
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade500,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
          Text(
            _fmt(hours),
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          Consumer<HealthDataProvider>(
            builder: (context, healthData, _) => SizedBox(
              height: 80,
              child: _HRLineChart(
                sleepSession: sleepSession ?? healthData.lastSleepSession,
                hrHistory: healthData.hrHistory,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(bedTime, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              Text(wakeTime, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            ],
          ),
        ],
      ),
    );
  }

  void _showLastNightHRDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (ctx, scroll) => SingleChildScrollView(
          controller: scroll,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'LAST NIGHT\'S HEART RATE',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.5),
              ),
              const SizedBox(height: 20),
              Consumer<HealthDataProvider>(
                builder: (context, healthData, _) => _LastNightHRChart(
                  sleepSession: healthData.lastSleepSession,
                  hrHistory: healthData.hrHistory,
                ),
              ),
              const SizedBox(height: 24),
              Consumer<HealthDataProvider>(
                builder: (context, healthData, _) {
                  final sleepSession = healthData.lastSleepSession;
                  final hrHistory = healthData.hrHistory;
                  
                  int? avgHR, minHR, maxHR;
                  
                  if (sleepSession != null && hrHistory.isNotEmpty) {
                    final sleepHR = hrHistory.where((r) => 
                      r.timestamp.isAfter(sleepSession.bedTime.subtract(const Duration(minutes: 30))) &&
                      r.timestamp.isBefore(sleepSession.wakeTime.add(const Duration(minutes: 30)))
                    ).toList();
                    
                    if (sleepHR.isNotEmpty) {
                      final hrValues = sleepHR.map((r) => r.bpm).toList();
                      avgHR = (hrValues.reduce((a, b) => a + b) / hrValues.length).round();
                      minHR = hrValues.reduce((a, b) => a < b ? a : b);
                      maxHR = hrValues.reduce((a, b) => a > b ? a : b);
                    }
                  }
                  
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('YURAK URISHI STATISTIKASI', style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1)),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _HRStat('O\'RTACHA', '${avgHR ?? 58}', 'BPM'),
                            _HRStat('ENG PAST', '${minHR ?? 52}', 'BPM'),
                            _HRStat('ENG YUQORI', '${maxHR ?? 85}', 'BPM'),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF000000),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'YURAK URISHI VA UYQU',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Heart rate naturally decreases during sleep. A lower heart rate indicates better recovery.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}

class _LastNightHRChart extends StatelessWidget {
  final SleepSession? sleepSession;
  final List<HeartRateReading>? hrHistory;
  
  const _LastNightHRChart({this.sleepSession, this.hrHistory});
  
  @override
  Widget build(BuildContext context) {
    List<FlSpot> spots = [];
    int? avgHR, minHR, maxHR;
    
    // Use real HR data if available
    if (sleepSession != null && hrHistory != null && hrHistory!.isNotEmpty) {
      // Filter HR readings during sleep period
      final sleepHR = hrHistory!.where((r) => 
        r.timestamp.isAfter(sleepSession!.bedTime.subtract(const Duration(minutes: 30))) &&
        r.timestamp.isBefore(sleepSession!.wakeTime.add(const Duration(minutes: 30)))
      ).toList();
      
      if (sleepHR.isNotEmpty) {
        final startTime = sleepHR.first.timestamp;
        final duration = sleepHR.last.timestamp.difference(startTime);
        
        // Calculate stats
        final hrValues = sleepHR.map((r) => r.bpm).toList();
        avgHR = (hrValues.reduce((a, b) => a + b) / hrValues.length).round();
        minHR = hrValues.reduce((a, b) => a < b ? a : b);
        maxHR = hrValues.reduce((a, b) => a > b ? a : b);
        
        // Create spots (sample if too many points)
        final sampleRate = sleepHR.length > 200 ? (sleepHR.length / 200).ceil() : 1;
        spots = sleepHR.asMap().entries.where((e) => e.key % sampleRate == 0).map((e) {
          final x = duration.inMinutes > 0 
              ? (e.value.timestamp.difference(startTime).inMinutes / duration.inMinutes) * 200
              : e.key.toDouble();
          return FlSpot(x, e.value.bpm.toDouble());
        }).toList();
      }
    }
    
    // No mock data - only show real data
    if (spots.isEmpty) {
      // Return empty chart if no data
      return Container(
        height: 250,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF000000),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'Ma\'lumotlar yo\'q',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
      );
    }

    return Container(
      height: 250,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF000000),
        borderRadius: BorderRadius.circular(12),
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 20,
            getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            show: true,
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 35,
                interval: 20,
                getTitlesWidget: (val, _) => Text(
                  '${val.toInt()}',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                ),
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: 50,
                getTitlesWidget: (val, _) {
                  int mins = (val * 2.4).round();
                  int hour = mins ~/ 60;
                  return Text(
                    '${hour.toString().padLeft(2, '0')}:00',
                    style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          minX: 0,
          maxX: 200,
          minY: 40,
          maxY: 100,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.3,
              gradient: const LinearGradient(
                colors: [Color(0xFF5B9BD5), Color(0xFF4A7FB8)],
              ),
              barWidth: 2,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF5B9BD5).withOpacity(0.3),
                    const Color(0xFF5B9BD5).withOpacity(0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HRStat extends StatelessWidget {
  final String label, value, unit;
  const _HRStat(this.label, this.value, this.unit);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        RichText(
          text: TextSpan(
            text: value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w300, color: Colors.white),
            children: [
              TextSpan(
                text: ' $unit',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HRLineChart extends StatelessWidget {
  final SleepSession? sleepSession;
  final List<HeartRateReading>? hrHistory;
  
  const _HRLineChart({this.sleepSession, this.hrHistory});
  
  @override
  Widget build(BuildContext context) {
    List<FlSpot> spots = [];
    
    // Use real HR data if available
    if (sleepSession != null && hrHistory != null && hrHistory!.isNotEmpty) {
      // Filter HR readings during sleep period
      final sleepHR = hrHistory!.where((r) => 
        r.timestamp.isAfter(sleepSession!.bedTime.subtract(const Duration(minutes: 30))) &&
        r.timestamp.isBefore(sleepSession!.wakeTime.add(const Duration(minutes: 30)))
      ).toList();
      
      if (sleepHR.isNotEmpty) {
        final startTime = sleepHR.first.timestamp;
        final duration = sleepHR.last.timestamp.difference(startTime);
        
        spots = sleepHR.asMap().entries.map((e) {
          final x = duration.inMinutes > 0 
              ? (e.value.timestamp.difference(startTime).inMinutes / duration.inMinutes) * 100
              : e.key.toDouble();
          return FlSpot(x, e.value.bpm.toDouble());
        }).toList();
      }
    }
    
    // No mock data - only show real data
    if (spots.isEmpty) {
      // Return empty chart if no data
      return Container(
        height: 200,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF000000),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'Ma\'lumotlar yo\'q',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
      );
    }
    

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 20,
          getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          show: true,
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 20,
              getTitlesWidget: (val, _) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  '${val.toInt()} bpm',
                  style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
                ),
              ),
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: 100,
        minY: 30,
        maxY: 100,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.2,
            color: const Color(0xFF5B9BD5),
            barWidth: 1.5,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }
}

// ===== SLEEP STAGES CARD =====
class _SleepStagesCard extends StatelessWidget {
  final int awakePct, lightPct, deepPct, remPct;
  final double awakeDur, lightDur, deepDur, remDur, totalDur, restorativeSleep;

  const _SleepStagesCard({
    required this.awakePct,
    required this.lightPct,
    required this.deepPct,
    required this.remPct,
    required this.awakeDur,
    required this.lightDur,
    required this.deepDur,
    required this.remDur,
    required this.totalDur,
    required this.restorativeSleep,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'TYPICAL RANGE',
      trailing: 'DURATION  ${_fmt(totalDur)}',
      child: Column(
        children: [
          _StageRow('AWAKE', awakePct, awakeDur, Colors.grey.shade400),
          const SizedBox(height: 14),
          _StageRow('LIGHT', lightPct, lightDur, const Color(0xFF9B8FE8)),
          const SizedBox(height: 14),
          _StageRow('SWS (DEEP)', deepPct, deepDur, const Color(0xFFE066FF)),
          const SizedBox(height: 14),
          _StageRow('REM', remPct, remDur, const Color(0xFF8B5CF6)),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => _showRestorativeDetail(context),
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE066FF), Color(0xFF8B5CF6)],
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'RESTORATIVE SLEEP',
                  style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1),
                ),
                const Spacer(),
                Text(
                  _fmt(restorativeSleep),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right, color: Colors.grey.shade500, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _StageRow(String label, int pct, double dur, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.2),
              ),
              child: Center(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 8),
            Text('$pct%', style: TextStyle(fontSize: 13, color: color)),
            const Spacer(),
            Text(_fmt(dur), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const SizedBox(width: 32),
            Expanded(
              child: Stack(
                children: [
                  Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: pct / 100,
                    child: Container(
                      height: 7,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showRestorativeDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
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
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'RESTORATIVE SLEEP',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.5),
              ),
              const SizedBox(height: 20),
              Text(
                _fmt(restorativeSleep),
                style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w300),
              ),
              const SizedBox(height: 24),
              
              // Deep vs REM comparison
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE066FF),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _DetailRow('SWS (DEEP)', _fmt(deepDur)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            color: Color(0xFF8B5CF6),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _DetailRow('REM', _fmt(remDur)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Visual pie chart
              Center(
                child: SizedBox(
                  width: 180,
                  height: 180,
                  child: CustomPaint(
                    painter: _RestorativePiePainter(deepDur, remDur),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Explanation
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF000000),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DEEP SLEEP (SWS)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFE066FF)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Deep Sleep is the most restorative stage. Muscles and tissues repair and grow during this phase.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.5),
                    ),
                    const Divider(color: Color(0xFF1A1A1A), height: 24),
                    const Text(
                      'REM SLEEP',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF8B5CF6)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'REM Sleep restores the brain and consolidates memory. Dreaming occurs during this stage.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}

class _RestorativePiePainter extends CustomPainter {
  final double deepDur, remDur;
  _RestorativePiePainter(this.deepDur, this.remDur);
  
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final total = deepDur + remDur;
    
    final paintDeep = Paint()
      ..color = const Color(0xFFE066FF)
      ..style = PaintingStyle.fill;
    
    final paintRem = Paint()
      ..color = const Color(0xFF8B5CF6)
      ..style = PaintingStyle.fill;
    
    // Deep arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      (deepDur / total) * 2 * math.pi,
      true,
      paintDeep,
    );
    
    // REM arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + (deepDur / total) * 2 * math.pi,
      (remDur / total) * 2 * math.pi,
      true,
      paintRem,
    );
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ===== HOURS VS NEEDED CARD =====
class _HoursVsNeededCard extends StatelessWidget {
  final double hoursSlept, hoursNeeded, healthyMin, strainAdd;

  const _HoursVsNeededCard({
    required this.hoursSlept,
    required this.hoursNeeded,
    required this.healthyMin,
    required this.strainAdd,
  });

  @override
  Widget build(BuildContext context) {
    int pct = ((hoursSlept / hoursNeeded) * 100).round();
    return _Card(
      title: 'HOURS VS. NEEDED',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '$pct%',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_drop_down, color: Colors.orange.shade400, size: 20),
            ],
          ),
          Text('90%', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(height: 12),
          _ProgressRow('HOURS OF SLEEP', hoursSlept, hoursNeeded, const Color(0xFF5B9BD5)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SLEEP NEEDED', style: TextStyle(fontSize: 11, color: Colors.grey.shade500, letterSpacing: 0.5)),
              Text(_fmt(hoursNeeded), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF000000),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                _InfoRow('Healthy Minimum', _fmt(healthyMin)),
                const SizedBox(height: 6),
                _InfoRow('Recent Strain', '+${_fmt(strainAdd)}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ProgressRow(String label, double current, double max, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, letterSpacing: 0.5)),
            Text(_fmt(current), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (current / max).clamp(0, 1),
            backgroundColor: const Color(0xFF1A1A1A),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _InfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade600),
              ),
            ),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
          ],
        ),
        Text(value, style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  String _fmt(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}

// ===== SLEEP CONSISTENCY CARD =====
class _SleepConsistencyCard extends StatelessWidget {
  const _SleepConsistencyCard();

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'SLEEP CONSISTENCY',
      child: Column(
        children: [
          Text(
            '--%',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w300, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

// ===== SLEEP EFFICIENCY CARD =====
class _SleepEfficiencyCard extends StatelessWidget {
  final int efficiency;
  final double asleep, awake;
  final int wakeEvents;

  const _SleepEfficiencyCard({
    required this.efficiency,
    required this.asleep,
    required this.awake,
    required this.wakeEvents,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'SLEEP EFFICIENCY',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('$efficiency%', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300)),
              const SizedBox(width: 6),
              Container(width: 8, height: 8, decoration: BoxDecoration(color: Colors.grey.shade500, shape: BoxShape.circle)),
            ],
          ),
          Text('$efficiency%', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(height: 16),
          _TimelineBar(asleep: asleep, awake: awake),
          const SizedBox(height: 16),
          const Divider(color: Color(0xFF1A1A1A)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 14, height: 14,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                const Text('WAKE EVENTS', style: TextStyle(fontSize: 12, letterSpacing: 0.5)),
                const Spacer(),
                Text('$wakeEvents', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineBar extends StatelessWidget {
  final double asleep, awake;
  const _TimelineBar({required this.asleep, required this.awake});

  @override
  Widget build(BuildContext context) {
    double total = asleep + awake;
    double asleepPct = asleep / total;
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('ASLEEP', style: TextStyle(fontSize: 11, color: Colors.grey.shade500, letterSpacing: 0.5)),
            Text(_fmt(asleep), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Container(
            height: 12,
            decoration: const BoxDecoration(color: Color(0xFF1A1A1A)),
            child: Row(
              children: [
                Expanded(
                  flex: (asleepPct * 100).round(),
                  child: Container(color: const Color(0xFF5B9BD5)),
                ),
                Expanded(
                  flex: ((1 - asleepPct) * 100).round(),
                  child: Container(color: const Color(0xFF1A1A1A)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('AWAKE', style: TextStyle(fontSize: 11, color: Colors.grey.shade500, letterSpacing: 0.5)),
            Text(_fmt(awake), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }

  String _fmt(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}

// ===== SLEEP STRESS CARD =====
class _SleepStressCard extends StatelessWidget {
  final int stressPercent;
  final double highHours, mediumHours, lowHours;

  const _SleepStressCard({
    required this.stressPercent,
    required this.highHours,
    required this.mediumHours,
    required this.lowHours,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'SLEEP STRESS',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('$stressPercent%', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w300)),
              const SizedBox(width: 6),
              Container(width: 8, height: 8, decoration: BoxDecoration(color: Colors.grey.shade500, shape: BoxShape.circle)),
            ],
          ),
          Text('$stressPercent%', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(height: 16),
          SizedBox(height: 100, child: _StressLineChart()),
          const SizedBox(height: 16),
          _StressRow('HIGH', _pct(highHours), highHours, const Color(0xFFF5A623)),
          _StressRow('MEDIUM', _pct(mediumHours), mediumHours, const Color(0xFF2ECC71)),
          _StressRow('LOW', _pct(lowHours), lowHours, const Color(0xFF5B9BD5)),
        ],
      ),
    );
  }

  int _pct(double hours) {
    final total = highHours + mediumHours + lowHours;
    if (total <= 0) return 0;
    return ((hours / total) * 100).round();
  }

  Widget _StressRow(String label, int pct, double hours, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontSize: 11, letterSpacing: 0.5)),
              const SizedBox(width: 8),
              Text('$pct%', style: TextStyle(fontSize: 11, color: color)),
              const Spacer(),
              Text(_fmt(hours), style: const TextStyle(fontSize: 13)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: pct / 100,
              backgroundColor: const Color(0xFF1A1A1A),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}

class _StressLineChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Use real stress data from provider - no mock data
    return Consumer<HealthDataProvider>(
      builder: (context, provider, _) {
        // Get real stress data if available
        final stressHistory = provider.hrHistory.isNotEmpty 
            ? provider.hrHistory.map((hr) => ((provider.currentStress?.level ?? 0) / 100.0).clamp(0.0, 1.0)).toList()
            : <double>[];
        
        // If no data, show empty chart
        if (stressHistory.isEmpty) {
          return Container(
            height: 200,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF000000),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                'No data available',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
          );
        }
        
        final spots = stressHistory.asMap().entries.map((e) => 
          FlSpot(e.key.toDouble(), e.value)
        ).toList();

        return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: 1,
          verticalInterval: 25,
          getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
          getDrawingVerticalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          show: true,
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (val, _) {
                if (val == 0 || val == 1 || val == 2 || val == 3) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      '${val.toInt()}.0',
                      style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 20,
              interval: 25,
              getTitlesWidget: (val, _) {
                if (val == 0) return Text('Start', style: TextStyle(fontSize: 9, color: Colors.grey.shade600));
                if (val == 50) return const Icon(Icons.nightlight, size: 12, color: Colors.grey);
                if (val == 100) return Text('End', style: TextStyle(fontSize: 9, color: Colors.grey.shade600));
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: 100,
        minY: 0,
        maxY: 3.5,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.15,
            color: const Color(0xFF2ECC71),
            barWidth: 1.5,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
      },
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

  String _getMetricType() {
    if (widget.title.contains('PERFORMANCE')) return 'performance';
    if (widget.title.contains('HOURS VS. NEEDED')) return 'hours_vs_needed';
    if (widget.title.contains('EFFICIENCY')) return 'efficiency';
    if (widget.title.contains('DEBT')) return 'debt';
    return 'hours_vs_needed';
  }

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: widget.title,
      hasChevron: true,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => Consumer<HealthDataProvider>(
              builder: (context, healthData, _) => SleepTrendViewScreen(
                metricTitle: widget.title,
                metricType: _getMetricType(),
                sessions: healthData.weeklySleepSessions,
              ),
            ),
          ),
        );
      },
      child: Column(
        children: [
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
                        '$day\n${value.toStringAsFixed(widget.suffix == '%' ? 0 : 2)}${widget.suffix}',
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
                            '${value.toStringAsFixed(widget.suffix == '%' ? 0 : 2)}${widget.suffix}',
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
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  '${widget.data.last.toStringAsFixed(widget.suffix == '%' ? 0 : 2)}${widget.suffix}',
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

// ===== WEEKLY DUAL POINT CHART =====
class _WeeklyDualPointChart extends StatefulWidget {
  final String title;
  final List<double> hoursSlept, hoursNeeded;
  final List<String> days;

  const _WeeklyDualPointChart({
    required this.title,
    required this.hoursSlept,
    required this.hoursNeeded,
    required this.days,
  });

  @override
  State<_WeeklyDualPointChart> createState() => _WeeklyDualPointChartState();
}

class _WeeklyDualPointChartState extends State<_WeeklyDualPointChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: widget.title,
      hasChevron: true,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => Consumer<HealthDataProvider>(
              builder: (context, healthData, _) => SleepTrendViewScreen(
                metricTitle: 'HOURS VS. NEEDED (HOURS)',
                metricType: 'hours_vs_needed',
                sessions: healthData.weeklySleepSessions,
              ),
            ),
          ),
        );
      },
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Legend(const Color(0xFF5B9BD5), 'HOURS OF SLEEP'),
              const SizedBox(width: 16),
              _Legend(const Color(0xFF2ECC71), 'SLEEP NEEDED'),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: _buildChart(),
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
                      ? const Color(0xFF5B9BD5)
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

  Widget _buildChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 10,
        minY: 0,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            tooltipRoundedRadius: 8,
            tooltipPadding: const EdgeInsets.all(8),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final day = groupIndex < widget.days.length ? widget.days[groupIndex] : '';
              final slept = groupIndex < widget.hoursSlept.length ? widget.hoursSlept[groupIndex] : 0;
              final needed = groupIndex < widget.hoursNeeded.length ? widget.hoursNeeded[groupIndex] : 0;
              return BarTooltipItem(
                '$day\nSlept: ${slept.toStringAsFixed(1)}h\nNeeded: ${needed.toStringAsFixed(1)}h',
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
              interval: 2.5,
              getTitlesWidget: (value, meta) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    '${value.toStringAsFixed(1)}h',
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
          horizontalInterval: 2.5,
          getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(7, (i) {
          final isLast = i == 6;
          final isTouched = _touchedIndex == i;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: widget.hoursNeeded[i] > 0 ? widget.hoursNeeded[i] : 0.1,
                color: isLast ? Colors.transparent : (isTouched ? const Color(0xFF2C3440) : const Color(0xFF1A1A1A)),
                width: isTouched ? 32 : 28,
                borderRadius: BorderRadius.circular(0),
                rodStackItems: isLast ? [
                  BarChartRodStackItem(0, widget.hoursSlept[i], isTouched ? const Color(0xFF6BC5E5) : const Color(0xFF5B9BD5)),
                  BarChartRodStackItem(widget.hoursSlept[i], widget.hoursNeeded[i], const Color(0xFF2C3440)),
                ] : [],
              ),
            ],
          );
        }),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (widget.hoursNeeded.isNotEmpty && widget.hoursNeeded.last > 0)
              HorizontalLine(
                y: widget.hoursNeeded.last,
                color: const Color(0xFF2ECC71),
                strokeWidth: 0,
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  labelResolver: (_) => '${widget.hoursNeeded.last.toStringAsFixed(2)}',
                  style: const TextStyle(color: Color(0xFF2ECC71), fontSize: 11),
                ),
              ),
            if (widget.hoursSlept.isNotEmpty && widget.hoursSlept.last > 0)
              HorizontalLine(
                y: widget.hoursSlept.last,
                color: const Color(0xFF5B9BD5),
                strokeWidth: 0,
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.bottomRight,
                  labelResolver: (_) => '${widget.hoursSlept.last.toStringAsFixed(2)}',
                  style: const TextStyle(color: Color(0xFF5B9BD5), fontSize: 11),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ===== WEEKLY STACKED BAR CHART =====
class _WeeklyStackedBarChart extends StatefulWidget {
  final String title;
  final List<double> deepData, remData;
  final List<String> days;

  const _WeeklyStackedBarChart({
    required this.title,
    required this.deepData,
    required this.remData,
    required this.days,
  });

  @override
  State<_WeeklyStackedBarChart> createState() => _WeeklyStackedBarChartState();
}

class _WeeklyStackedBarChartState extends State<_WeeklyStackedBarChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: widget.title,
      hasChevron: true,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Legend(const Color(0xFFE066FF), 'DEEP SLEEP'),
              const SizedBox(width: 16),
              _Legend(const Color(0xFF8B5CF6), 'REM SLEEP'),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 5,
                minY: 0,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    tooltipRoundedRadius: 8,
                    tooltipPadding: const EdgeInsets.all(8),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final day = groupIndex < widget.days.length ? widget.days[groupIndex] : '';
                      final deep = groupIndex < widget.deepData.length ? widget.deepData[groupIndex] : 0;
                      final rem = groupIndex < widget.remData.length ? widget.remData[groupIndex] : 0;
                      final total = deep + rem;
                      return BarTooltipItem(
                        '$day\nDeep: ${deep.toStringAsFixed(1)}h\nREM: ${rem.toStringAsFixed(1)}h\nTotal: ${total.toStringAsFixed(1)}h',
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
                      interval: 1.25,
                      getTitlesWidget: (value, meta) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            '${value.toStringAsFixed(1)}h',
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
                  horizontalInterval: 1.25,
                  getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (i) {
                  final isLast = i == 6;
                  final isTouched = _touchedIndex == i;
                  final total = widget.deepData[i] + widget.remData[i];
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: total > 0 ? total : 0.1,
                        color: isTouched ? const Color(0xFF2C3440) : const Color(0xFF1A1A1A),
                        width: isTouched ? 28 : 24,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        rodStackItems: isLast ? [
                          BarChartRodStackItem(0, widget.remData[i], isTouched ? const Color(0xFF9B6CF6) : const Color(0xFF8B5CF6)),
                          BarChartRodStackItem(widget.remData[i], total, isTouched ? const Color(0xFFE566FF) : const Color(0xFFE066FF)),
                        ] : [],
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          if (widget.deepData.last + widget.remData.last > 0)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  '${(widget.deepData.last + widget.remData.last).toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: widget.days.map((d) {
              final isLast = d == widget.days.last;
              return Text(d, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: isLast ? Colors.white : Colors.grey.shade600));
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ===== SLEEP CONSISTENCY CHART CARD =====
class _SleepConsistencyChartCard extends StatelessWidget {
  final List<String> days;
  const _SleepConsistencyChartCard({required this.days});

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'SLEEP CONSISTENCY',
      hasChevron: true,
      child: Column(
        children: [
          const SizedBox(height: 20),
          Icon(Icons.watch, size: 48, color: Colors.grey.shade700),
          const SizedBox(height: 16),
          const Text(
            'Keep Wearing Your WHOOP',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'WHOOP automatically measures how similar your wake and bed time are over a rolling 4-day period.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500, height: 1.4),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ===== TIME IN BED CHART (real data from sleep sessions) =====
class _TimeInBedChart extends StatelessWidget {
  final List<String> days;
  final List<SleepSession> weekSessions;
  const _TimeInBedChart({required this.days, required this.weekSessions});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Build 7-day bed/wake data from real sessions
    final bedHours = <double>[];
    final wakeHours = <double>[];
    for (int i = 0; i < 7; i++) {
      final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
      SleepSession? session;
      for (var s in weekSessions) {
        final sd = DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day);
        if (sd.year == date.year && sd.month == date.month && sd.day == date.day) {
          session = s;
          break;
        }
      }
      if (session != null) {
        // Convert bed/wake to hour of day (fractional)
        double bed = session.bedTime.hour + session.bedTime.minute / 60.0;
        double wake = session.wakeTime.hour + session.wakeTime.minute / 60.0;
        bedHours.add(bed);
        wakeHours.add(wake);
      } else {
        bedHours.add(0);
        wakeHours.add(0);
      }
    }

    // Determine bed/wake labels from last available session
    String bedLabel = '--:--';
    String wakeLabel = '--:--';
    for (int i = 6; i >= 0; i--) {
      if (bedHours[i] > 0 || wakeHours[i] > 0) {
        final bH = bedHours[i].floor();
        final bM = ((bedHours[i] - bH) * 60).round();
        bedLabel = '${bH.toString().padLeft(2, '0')}:${bM.toString().padLeft(2, '0')}';
        final wH = wakeHours[i].floor();
        final wM = ((wakeHours[i] - wH) * 60).round();
        wakeLabel = '${wH.toString().padLeft(2, '0')}:${wM.toString().padLeft(2, '0')}';
        break;
      }
    }

    return _Card(
      title: 'TIME IN BED',
      hasChevron: true,
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 24,
                minY: 0,
                barTouchData: BarTouchData(enabled: false),
                titlesData: const FlTitlesData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 6,
                  getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (i) {
                  final hasSleep = bedHours[i] > 0 || wakeHours[i] > 0;
                  final isLast = i == 6;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: hasSleep ? wakeHours[i] : 0.1,
                        fromY: hasSleep ? bedHours[i] : 0,
                        color: hasSleep
                            ? (isLast ? const Color(0xFF5B9BD5) : const Color(0xFF3A7BC8))
                            : const Color(0xFF1A1A1A),
                        width: 24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(bedLabel, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  const SizedBox(height: 60),
                  Text(wakeLabel, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: days.map((d) {
              final isLast = d == days.last;
              return Text(d, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: isLast ? Colors.white : Colors.grey.shade600));
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ===== WEEKLY STRESS CHART (real data) =====
class _WeeklyStressChart extends StatelessWidget {
  final List<String> days;
  final List<double> weekHighStress;
  final List<double> weekMedStress;
  const _WeeklyStressChart({
    required this.days,
    required this.weekHighStress,
    required this.weekMedStress,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate max for chart scale
    double maxVal = 0;
    for (int i = 0; i < 7; i++) {
      final total = weekHighStress[i] + weekMedStress[i];
      if (total > maxVal) maxVal = total;
    }
    if (maxVal < 1) maxVal = 1;

    // Latest day's total for label
    final lastTotal = weekHighStress.last + weekMedStress.last;
    final labelH = lastTotal.floor();
    final labelM = ((lastTotal - labelH) * 60).round();
    final totalLabel = '$labelH:${labelM.toString().padLeft(2, '0')}';

    return _Card(
      title: 'SLEEP STRESS',
      hasChevron: true,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Legend(const Color(0xFFF5A623), 'HIGH'),
              const SizedBox(width: 16),
              _Legend(const Color(0xFF2ECC71), 'MEDIUM'),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxVal,
                barTouchData: BarTouchData(enabled: false),
                titlesData: const FlTitlesData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxVal / 4,
                  getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFF1A1A1A), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (i) {
                  final isLast = i == 6;
                  final high = weekHighStress[i];
                  final med = weekMedStress[i];
                  final total = high + med;
                  final hasData = total > 0;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: hasData ? total : 0.01,
                        color: hasData
                            ? (isLast ? const Color(0xFF2ECC71) : const Color(0xFF3A7BC8))
                            : const Color(0xFF1A1A1A),
                        width: 24,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        rodStackItems: hasData && high > 0 ? [
                          BarChartRodStackItem(med, total, const Color(0xFFF5A623)),
                        ] : [],
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(totalLabel, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: days.map((d) {
              final isLast = d == days.last;
              return Text(d, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: isLast ? Colors.white : Colors.grey.shade600));
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ===== LEGEND =====
class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, letterSpacing: 0.5)),
      ],
    );
  }
}

// ===== GENERIC CARD =====
class _Card extends StatelessWidget {
  final String title;
  final String? trailing;
  final bool hasChevron;
  final Widget child;
  final VoidCallback? onTap;

  const _Card({
    required this.title,
    this.trailing,
    this.hasChevron = false,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A1F2A), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1.2)),
                if (trailing != null)
                  Text(trailing!, style: const TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1))
                else if (hasChevron || onTap != null)
                  const Icon(Icons.chevron_right, color: Colors.grey, size: 20)
                else
                  const Icon(Icons.info_outline, color: Colors.grey, size: 18),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

// ===== DETAIL SHEETS =====
class _HoursVsNeededDetail extends StatelessWidget {
  final double hoursSlept, hoursNeeded, healthyMin, strainAdd;
  const _HoursVsNeededDetail({
    required this.hoursSlept,
    required this.hoursNeeded,
    required this.healthyMin,
    required this.strainAdd,
  });

  @override
  Widget build(BuildContext context) {
    int pct = ((hoursSlept / hoursNeeded) * 100).round();
    double deficit = hoursNeeded - hoursSlept;
    bool isGood = pct >= 90;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('$pct%', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w300)),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isGood ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isGood ? 'OPTIMAL' : 'DEFICIT',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isGood ? Colors.green : Colors.orange,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        
        // Visual comparison
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _DetailRow('HOURS OF SLEEP', _fmt(hoursSlept)),
              const SizedBox(height: 12),
              Stack(
                children: [
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFF000000),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: (hoursSlept / hoursNeeded).clamp(0.0, 1.0),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF5B9BD5),
                            isGood ? Colors.green : Colors.orange,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _DetailRow('SLEEP NEEDED', _fmt(hoursNeeded)),
            ],
          ),
        ),
        
        const SizedBox(height: 20),
        
        // Breakdown
        const Text(
          'BREAKDOWN',
          style: TextStyle(fontSize: 11, letterSpacing: 1.5, color: Colors.grey),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF000000),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              _DetailRow('Healthy Minimum', _fmt(healthyMin)),
              const Divider(color: Color(0xFF1A1A1A), height: 20),
              _DetailRow('Recent Strain', '+${_fmt(strainAdd)}'),
              const Divider(color: Color(0xFF1A1A1A), height: 20),
              _DetailRow('Sleep Debt', deficit > 0 ? _fmt(deficit) : '0:00', 
                valueColor: deficit > 0 ? Colors.orange : Colors.green),
            ],
          ),
        ),
        
        const SizedBox(height: 24),
        
        // Tips
        if (!isGood) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline, color: Colors.orange, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'You needed ${_fmt(deficit)} more sleep. Try going to bed earlier tomorrow.',
                    style: const TextStyle(color: Colors.orange, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _fmt(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label, value;
  final Color? valueColor;
  const _DetailRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade500, letterSpacing: 0.5)),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: valueColor ?? Colors.white)),
      ],
    );
  }
}

class _SleepConsistencyDetail extends StatelessWidget {
  const _SleepConsistencyDetail();

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthDataProvider>(
      builder: (context, healthData, _) {
        final sessions = healthData.weeklySleepSessions;
        final consistency = _calculateConsistency(sessions);
        
        if (consistency == null) {
          return Column(
            children: [
              Text('--%', style: TextStyle(fontSize: 48, fontWeight: FontWeight.w300, color: Colors.grey.shade500)),
              const SizedBox(height: 20),
              Text(
                'Sleep Consistency tracks how similar your bed and wake times are over a 4-day rolling period. Keep wearing your device to see your consistency score.',
                style: TextStyle(color: Colors.grey.shade400, height: 1.5),
              ),
            ],
          );
        }
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('$consistency%', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w300)),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: consistency >= 70 ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    consistency >= 70 ? 'CONSISTENT' : 'NEEDS WORK',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: consistency >= 70 ? Colors.green : Colors.orange,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Sleep Consistency tracks how similar your bed and wake times are over a 4-day rolling period.',
              style: TextStyle(color: Colors.grey.shade400, height: 1.5),
            ),
            if (sessions.length >= 4) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('LAST 4 DAYS', style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1)),
                    const SizedBox(height: 12),
                    ...sessions.sublist(sessions.length - 4).asMap().entries.map((e) {
                      final session = e.value;
                      final bedTime = '${session.bedTime.hour.toString().padLeft(2, '0')}:${session.bedTime.minute.toString().padLeft(2, '0')}';
                      final wakeTime = '${session.wakeTime.hour.toString().padLeft(2, '0')}:${session.wakeTime.minute.toString().padLeft(2, '0')}';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Day ${e.key + 1}', style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
                            Text('$bedTime - $wakeTime', style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
  
  int? _calculateConsistency(List<SleepSession> sessions) {
    if (sessions.length < 4) return null;
    
    final recentSessions = sessions.sublist(sessions.length - 4);
    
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
    
    return ((bedConsistency + wakeConsistency) / 2).round();
  }
}

class _SleepEfficiencyDetail extends StatelessWidget {
  final int efficiency;
  final double asleep, awake;
  final int wakeEvents;

  const _SleepEfficiencyDetail({
    required this.efficiency,
    required this.asleep,
    required this.awake,
    required this.wakeEvents,
  });

  @override
  Widget build(BuildContext context) {
    double totalTime = asleep + awake;
    bool isGood = efficiency >= 85;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('$efficiency%', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w300)),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isGood ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isGood ? 'OPTIMAL' : 'NEEDS IMPROVEMENT',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isGood ? Colors.green : Colors.orange,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        
        // Visual pie chart
        Center(
          child: SizedBox(
            width: 150,
            height: 150,
            child: CustomPaint(
              painter: _EfficiencyPiePainter(asleep, awake),
            ),
          ),
        ),
        
        const SizedBox(height: 24),
        
        // Stats
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(width: 16, height: 16, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF5B9BD5))),
                  const SizedBox(width: 8),
                  Expanded(child: _DetailRow('ASLEEP', _fmt(asleep))),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey.shade700)),
                  const SizedBox(width: 8),
                  Expanded(child: _DetailRow('AWAKE', _fmt(awake))),
                ],
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF000000),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              _DetailRow('WAKE EVENTS', '$wakeEvents'),
              const SizedBox(height: 8),
              Text(
                'You woke up $wakeEvents times during sleep. Ideal: fewer than 10.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _fmt(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}

class _EfficiencyPiePainter extends CustomPainter {
  final double asleep, awake;
  _EfficiencyPiePainter(this.asleep, this.awake);
  
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final total = asleep + awake;
    
    final paintAsleep = Paint()
      ..color = const Color(0xFF5B9BD5)
      ..style = PaintingStyle.fill;
    
    final paintAwake = Paint()
      ..color = Colors.grey.shade700
      ..style = PaintingStyle.fill;
    
    // Asleep arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      (asleep / total) * 2 * math.pi,
      true,
      paintAsleep,
    );
    
    // Awake arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + (asleep / total) * 2 * math.pi,
      (awake / total) * 2 * math.pi,
      true,
      paintAwake,
    );
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SleepStressDetail extends StatelessWidget {
  final int stressPercent;
  final double highHours, mediumHours, lowHours;

  const _SleepStressDetail({
    required this.stressPercent,
    required this.highHours,
    required this.mediumHours,
    required this.lowHours,
  });

  @override
  Widget build(BuildContext context) {
    double totalHours = highHours + mediumHours + lowHours;
    bool isGood = stressPercent <= 10;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('$stressPercent%', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w300)),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isGood ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isGood ? 'LOW STRESS' : 'HIGH STRESS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isGood ? Colors.green : Colors.red,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        
        // Stress bars visualization
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _buildStressBar('HIGH', highHours, totalHours, Colors.red),
              const SizedBox(height: 16),
              _buildStressBar('MEDIUM', mediumHours, totalHours, Colors.orange),
              const SizedBox(height: 16),
              _buildStressBar('LOW', lowHours, totalHours, Colors.green),
            ],
          ),
        ),
        
        const SizedBox(height: 24),
        
        // Explanation
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF000000),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sleep Stress nima?',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Sleep stress is calculated from heart rate and HRV. Low stress indicates better sleep quality and recovery.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.5),
              ),
            ],
          ),
        ),
        
        if (!isGood) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_outlined, color: Colors.orange, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'High stress aniqlandi. Relaksatsiya texnikalarini sinab ko\'ring.',
                    style: const TextStyle(color: Colors.orange, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
  
  Widget _buildStressBar(String label, double hours, double total, Color color) {
    double percentage = total > 0 ? (hours / total) : 0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade400, letterSpacing: 0.5),
                ),
              ],
            ),
            Text(
              _fmt(hours),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Stack(
          children: [
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFF000000),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            FractionallySizedBox(
              widthFactor: percentage.clamp(0.0, 1.0),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _fmt(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}

// ===== SLEEP PERFORMANCE DETAIL =====
class _SleepPerformanceDetail extends StatelessWidget {
  final int performance;
  final double hoursSlept;
  final double hoursNeeded;
  final int efficiency;
  final int stress;
  final double restorative;
  final double deep;
  final double rem;

  const _SleepPerformanceDetail({
    required this.performance,
    required this.hoursSlept,
    required this.hoursNeeded,
    required this.efficiency,
    required this.stress,
    required this.restorative,
    required this.deep,
    required this.rem,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthDataProvider>(
      builder: (context, healthData, _) {
        final sleepSession = healthData.lastSleepSession;
        final weekSessions = healthData.weeklySleepSessions;
        
        bool isOptimal = performance >= 85;
        bool isGood = performance >= 70;
        
        // Calculate consistency
        final consistency = _calculateConsistency(weekSessions);
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Performance Score with Ring
            Center(
              child: SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _FullCirclePainter(
                        progress: performance / 100,
                        bgColor: const Color(0xFF1A1A1A),
                        progressColor: isOptimal 
                            ? Colors.green 
                            : isGood 
                                ? Colors.orange 
                                : Colors.red,
                        strokeWidth: 10,
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$performance',
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w300,
                              color: Colors.white,
                            ),
                          ),
                          const Text(
                            '%',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w300,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Status Badge
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isOptimal 
                      ? Colors.green.withOpacity(0.2) 
                      : isGood 
                          ? Colors.orange.withOpacity(0.2)
                          : Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isOptimal 
                        ? Colors.green 
                        : isGood 
                            ? Colors.orange 
                            : Colors.red,
                    width: 1,
                  ),
                ),
                child: Text(
                  isOptimal ? 'OPTIMAL' : isGood ? 'GOOD' : 'NEEDS WORK',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isOptimal ? Colors.green : isGood ? Colors.orange : Colors.red,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            
            // Explanation
            Text(
              'Sleep Performance measures your sleep duration vs. need, consistency, efficiency, and stress.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.6),
            ),
            const SizedBox(height: 32),
            
            // Breakdown Section
            const Text(
              'BREAKDOWN',
              style: TextStyle(fontSize: 11, letterSpacing: 1.5, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF000000), width: 1),
              ),
              child: Column(
                children: [
                  _DetailRow('Hours vs. Needed', '${((hoursSlept / hoursNeeded) * 100).round()}%'),
                  const Divider(color: Color(0xFF000000), height: 24),
                  _DetailRow('Sleep Efficiency', '$efficiency%'),
                  const Divider(color: Color(0xFF000000), height: 24),
                  _DetailRow('Sleep Consistency', consistency != null ? '$consistency%' : 'Calibrating'),
                  const Divider(color: Color(0xFF000000), height: 24),
                  _DetailRow('Sleep Stress', '$stress%'),
                  const Divider(color: Color(0xFF000000), height: 24),
                  _DetailRow('Restorative Sleep', _fmtSleep(restorative)),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Restorative Sleep Breakdown
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF000000),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1A1A1A), width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'RESTORATIVE SLEEP',
                    style: TextStyle(fontSize: 11, letterSpacing: 1, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE066FF),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DetailRow('Deep Sleep (SWS)', _fmtSleep(deep)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: Color(0xFF8B5CF6),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DetailRow('REM Sleep', _fmtSleep(rem)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Sleep Session Details
            if (sleepSession != null) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'LAST NIGHT\'S SLEEP',
                      style: TextStyle(fontSize: 11, letterSpacing: 1, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    _DetailRow('Bed Time', _formatTime(sleepSession.bedTime)),
                    const SizedBox(height: 12),
                    _DetailRow('Wake Time', _formatTime(sleepSession.wakeTime)),
                    const SizedBox(height: 12),
                    _DetailRow('Total Duration', _fmtSleep(sleepSession.duration.inMinutes / 60.0)),
                    const SizedBox(height: 12),
                    _DetailRow('Wake Events', '${sleepSession.wakeEvents}'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
            
            // Tips
            if (!isOptimal) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.withOpacity(0.3), width: 1),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline, color: Colors.orange, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TAVSIYA',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            performance < 70
                                ? 'To improve Sleep Quality, try going to bed earlier and maintaining a consistent sleep schedule. Going to sleep and waking up at the same time each day is key.'
                                : 'To further improve Sleep Quality, reduce stress, avoid screens before bed, and keep a relaxing pre-sleep routine to optimize your sleep timing.',
                            style: const TextStyle(color: Colors.orange, fontSize: 13, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  int? _calculateConsistency(List<SleepSession> sessions) {
    if (sessions.length < 4) return null;
    
    final recentSessions = sessions.length >= 4 
        ? sessions.sublist(sessions.length - 4)
        : sessions;
    
    if (recentSessions.length < 2) return null;
    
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
    
    return ((bedConsistency + wakeConsistency) / 2).round();
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _fmtSleep(double h) {
    int hr = h.floor();
    int mn = ((h - hr) * 60).round();
    return '$hr:${mn.toString().padLeft(2, '0')}';
  }
}
