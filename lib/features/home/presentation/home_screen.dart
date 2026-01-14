import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/services/health_metrics_service.dart';
import '../../sleep/presentation/sleep_detail_screen.dart';
import '../../recovery/presentation/recovery_detail_screen.dart';
import '../../strain/presentation/strain_detail_screen.dart';
import '../../activity/presentation/activity_screen.dart';
import '../../device/presentation/device_screen.dart';
import '../../health/presentation/health_screen.dart';
import '../../recovery/presentation/recovery_trend_view_screen.dart';
import '../../age/presentation/age_screen.dart';
import '../../journal/presentation/journal_screen.dart';
import '../../plan/presentation/plan_screen.dart';
import '../../../core/widgets/battery_calorie_widget.dart';
import '../../../core/services/plan_service.dart';
import '../../../core/models/plan_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _selectedDate = DateTime.now();
  final String userName = 'Asilbek';
  final HealthMetricsService _metricsService = HealthMetricsService();
  
  // Historical data cache
  Map<String, Map<String, dynamic>> _historicalDataCache = {};
  bool _isLoadingHistorical = false;

  void _previousDay() {
    setState(() {
      _selectedDate = _selectedDate.subtract(const Duration(days: 1));
    });
    // Load historical data for new date
    _loadHistoricalData(_selectedDate);
  }

  void _nextDay() {
    if (_selectedDate.isBefore(DateTime.now())) {
      setState(() {
        _selectedDate = _selectedDate.add(const Duration(days: 1));
      });
      // Load historical data for new date
      _loadHistoricalData(_selectedDate);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00E0FF),
              onPrimary: Colors.black,
              surface: Color(0xFF0B1020),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF0B1020),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      // Load historical data for selected date
      _loadHistoricalData(picked);
    }
  }

  Future<void> _loadHistoricalData(DateTime date) async {
    // Check if today - no need to load
    final now = DateTime.now();
    final isDateToday = date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
    if (isDateToday) return;
    
    // Check cache first
    final dateKey = _formatDateKey(date);
    if (_historicalDataCache.containsKey(dateKey)) {
      return; // Already cached
    }
    
    setState(() => _isLoadingHistorical = true);
    
    try {
      final summary = await _metricsService.getDailySummary(date);
      if (summary != null && mounted) {
        setState(() {
          _historicalDataCache[dateKey] = summary;
          _isLoadingHistorical = false;
        });
      } else if (mounted) {
        setState(() => _isLoadingHistorical = false);
      }
    } catch (e) {
      print('Error loading historical data: $e');
      if (mounted) {
        setState(() => _isLoadingHistorical = false);
      }
    }
  }

  String _formatDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic>? _getHistoricalData() {
    if (_isToday) return null;
    final dateKey = _formatDateKey(_selectedDate);
    return _historicalDataCache[dateKey];
  }

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  @override
  void initState() {
    super.initState();
    // Load historical data if not today
    if (!_isToday) {
      _loadHistoricalData(_selectedDate);
    }

    // Load last 7 days daily summaries for trends (after first frame)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<HealthDataProvider>(context, listen: false);
      provider.loadDailyHistory(days: 7);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthDataProvider>(
      builder: (context, provider, _) {
        // Get data for selected date
        final isToday = _isToday;
        final historicalData = _getHistoricalData();
        
        // If today, use real-time data; otherwise use historical data
        // No default values - show 0 if no data
        final sleepScore = isToday 
            ? provider.sleepScore
            : (historicalData?['sleepScore'] as num?)?.toInt() ?? 0;
        final recoveryScore = isToday
            ? provider.recoveryScore
            : (historicalData?['recoveryScore'] as num?)?.toInt() ?? 0;
        final strainScore = isToday
            ? provider.strainScore
            : (historicalData?['strainScore'] as num?)?.toDouble() ?? 0.0;
        final isConnected = provider.isConnected;
        final currentHR = isToday ? provider.currentHR : 0; // Only show live HR for today

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _TodayHeader(
                  isToday: _isToday,
                  selectedDate: _selectedDate,
                  onPrevious: _previousDay,
                  onNext: _nextDay,
                  onDateTap: () => _selectDate(context),
                  isConnected: isConnected,
                  onDeviceTap: () => _navigateToDetail(context, const DeviceScreen()),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Loading indicator for historical data
                        if (_isLoadingHistorical && !isToday) ...[
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Little top spacing so circles are not clipped
                        const SizedBox(height: 12),

                        // Triple Metrics Row (Sleep / Recovery / Strain) – old circular design
                        _TripleMetricsRow(
                          sleepScore: sleepScore,
                          recoveryScore: recoveryScore,
                          strainScore: strainScore,
                          onSleepTap: () => _navigateToDetail(context, const SleepDetailScreen()),
                          onRecoveryTap: () => _navigateToDetail(context, const RecoveryDetailScreen()),
                          onStrainTap: () => _navigateToDetail(context, const StrainDetailScreen()),
                        ),
                        const SizedBox(height: 20),

                        // Optional live banner under circles (only when connected)
                        if (isToday && isConnected && currentHR > 0) ...[
                          _LiveHRBanner(
                            hr: currentHR,
                            // Show normalized HRV score (0–100) instead of raw ms
                            hrv: provider.hrvScore,
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Missing data / info card (WHOOP-style)
                        const _InfoMessageCard(
                          title: 'Missing Data',
                          message:
                              'WHOOP hasn\'t received data in 3 days. Remember to charge your device so you don\'t miss out on your full week of personalized insights!',
                        ),
                        const SizedBox(height: 20),

                        // Health Monitor and Stress Monitor Cards
                        Row(
                          children: [
                            Expanded(
                              child: _SimpleCard(
                                label: 'HEALTH MONITOR',
                                description: isConnected ? 'HR: $currentHR bpm' : 'No Data Available',
                                icon: Icons.monitor_heart_outlined,
                                onTap: () {
                                  // Navigate to Health screen
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const HealthScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _SimpleCard(
                                label: 'STRESS MONITOR',
                                description: 'No Data Available',
                                icon: Icons.bolt_outlined,
                                onTap: () {
                                  _showStressDialog(context, provider);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // My Day section header + add button
                        const _SectionHeaderWithAction(
                          title: 'My Day',
                        ),
                        const SizedBox(height: 16),

                        // Today's Activities card
                        _TodaysActivitiesCard(
                          onAddActivity: () => _navigateToDetail(context, const ActivityScreen()),
                          onStartActivity: () => _navigateToDetail(context, const ActivityScreen()),
                        ),
                        const SizedBox(height: 16),

                        // Tonight's Sleep card
                        _TonightSleepCard(
                          onTap: () => _showSleepSettingsDialog(context),
                        ),
                        const SizedBox(height: 24),

                        // Battery Calorie Widget
                        Consumer<HealthDataProvider>(
                          builder: (context, provider, _) {
                            final planService = PlanService();
                            return FutureBuilder(
                              future: planService.getPlan(),
                              builder: (context, snapshot) {
                                final plan = snapshot.data ?? UserPlan.defaultPlan();
                                final goalCalories = plan.dailyCalorieGoal;
                                return BatteryCalorieWidget(
                                  currentCalories: provider.todayCalories,
                                  goalCalories: goalCalories,
                                );
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        // My Dashboard section – placed right after Tonight's Sleep
                        _MyDashboardSection(provider: provider),
                        const SizedBox(height: 24),

                        // Age, Journal, Plan Cards
                        Row(
                          children: [
                            Expanded(
                              child: _FeatureCard(
                                icon: Icons.calendar_today,
                                label: 'AGE',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const AgeScreen()),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _FeatureCard(
                                icon: Icons.book,
                                label: 'JOURNAL',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const JournalScreen()),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _FeatureCard(
                                icon: Icons.assignment,
                                label: 'MY PLAN',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const PlanScreen()),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Bottom Stress Monitor section (graph-style card)
                        _HomeStressMonitorCard(
                          lastUpdatedText: 'Last updated ${TimeOfDay.now().format(context)}',
                          onTap: () => _showStressDialog(context, provider),
                        ),
                        const SizedBox(height: 16),

                        // Bottom Strain & Recovery chart section
                        _StrainRecoveryCard(
                          strainScore: strainScore,
                          recoveryScore: recoveryScore,
                          onOpenDetails: () => _openStrainRecoveryTrend(context, provider),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _navigateToDetail(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  void _openStrainRecoveryTrend(BuildContext context, HealthDataProvider provider) {
    final history = provider.dailyHistory;

    final hasStrainData =
        history.any((d) => d.strainScore > 0) || provider.strainScore > 0;
    if (!hasStrainData) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1C2128),
          title: const Text(
            'Strain ma\'lumotlari yo\'q',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Strain ko\'rinishi uchun yurak urishi ma\'lumotlari yetarli bo\'lishi va kun davomida yetarlicha faoliyat (yurish, yugurish, mashq) bo\'lishi kerak.\n\n'
            'Qurilmani taqib, odatdagidek kunlik harakat qiling – keyingi kunlarda Strain & Recovery grafigi to\'ladi.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tushunarli'),
            ),
          ],
        ),
      );
      return;
    }
    List<String> labels;
    List<double> strainValues;

    if (history.isNotEmpty) {
      final recent = history.length > 7 ? history.sublist(history.length - 7) : history;
      labels = recent.map((d) => '${d.date.day}').toList();
      strainValues = recent.map((d) => d.strainScore).toList();
    } else {
      final now = DateTime.now();
      labels = List.generate(7, (i) {
        final date = now.subtract(Duration(days: 6 - i));
        return '${date.day}';
      });
      strainValues = List<double>.filled(7, provider.strainScore);
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecoveryTrendViewScreen(
          metricTitle: 'Strain & Recovery',
          values: strainValues,
          labels: labels,
        ),
      ),
    );
  }

  void _showStressDialog(BuildContext context, HealthDataProvider provider) {
    // Calculate stress from HRV - lower HRV = higher stress
    double stressLevel = 0.35; // default
    String stressText = 'Stress darajangiz past';
    Color stressColor = const Color(0xFF10B981);
    
    if (provider.currentHRV != null && provider.currentHRV! > 0) {
      // HRV-based stress calculation
      // Normal HRV range: 20-100ms, higher is better
      double hrv = provider.currentHRV!;
      if (hrv >= 60) {
        stressLevel = 0.2;
        stressText = 'Stress darajangiz juda past';
        stressColor = const Color(0xFF10B981);
      } else if (hrv >= 40) {
        stressLevel = 0.35;
        stressText = 'Stress darajangiz past';
        stressColor = const Color(0xFF10B981);
      } else if (hrv >= 25) {
        stressLevel = 0.55;
        stressText = 'Stress darajangiz o\'rtacha';
        stressColor = const Color(0xFFF59E0B);
      } else {
        stressLevel = 0.75;
        stressText = 'Stress darajangiz yuqori';
        stressColor = const Color(0xFFEF4444);
      }
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0B1020),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(Icons.bolt, color: Color(0xFFF59E0B)),
            SizedBox(width: 8),
            Text('Stress Monitor'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            SizedBox(
              width: 100,
              height: 100,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: stressLevel,
                    strokeWidth: 8,
                    backgroundColor: Colors.grey.shade800,
                    valueColor: AlwaysStoppedAnimation<Color>(stressColor),
                  ),
                  Center(
                    child: Text(
                      '${(stressLevel * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              stressText,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: stressColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              provider.isConnected
                  ? 'HRV: ${provider.currentHRV != null ? provider.currentHRV!.clamp(0.0, 100.0).toStringAsFixed(1) : "--"} ms asosida hisoblangan'
                  : 'Aniq natija uchun qurilmani ulang',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Yopish'),
          ),
        ],
      ),
    );
  }

  void _showSleepSettingsDialog(BuildContext context) {
    TimeOfDay bedtime = const TimeOfDay(hour: 22, minute: 30);
    TimeOfDay wakeTime = const TimeOfDay(hour: 6, minute: 30);
    bool alarmEnabled = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0B1020),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Uyqu sozlamalari',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.bedtime, color: Color(0xFF6366F1)),
                title: const Text('Yotish vaqti'),
                subtitle: Text(bedtime.format(context)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: bedtime,
                  );
                  if (picked != null) {
                    setModalState(() => bedtime = picked);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.alarm, color: Color(0xFF00E0FF)),
                title: const Text('Turish vaqti'),
                subtitle: Text(wakeTime.format(context)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: wakeTime,
                  );
                  if (picked != null) {
                    setModalState(() => wakeTime = picked);
                  }
                },
              ),
              SwitchListTile(
                title: const Text('Budilnik'),
                subtitle: Text(alarmEnabled ? 'Yoqilgan' : 'O\'chirilgan'),
                value: alarmEnabled,
                activeColor: const Color(0xFF00E0FF),
                onChanged: (value) {
                  setModalState(() => alarmEnabled = value);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Uyqu sozlamalari saqlandi!')),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E0FF),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Saqlash'),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}

// Live HR Banner widget
class _LiveHRBanner extends StatelessWidget {
  final int hr;
  // HRV score 0–100 (normalized), not raw ms
  final double? hrv;
  
  const _LiveHRBanner({required this.hr, this.hrv});
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1A472A).withOpacity(0.8),
            const Color(0xFF0D1117),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.favorite, color: Colors.red, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'LIVE',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  color: Colors.green,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  Text(
                    '$hr',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    ' bpm',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          if (hrv != null && hrv! > 0) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'HRV SCORE',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 2,
                    color: Colors.grey,
                  ),
                ),
                Text(
                  hrv!.toStringAsFixed(0),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TodayHeader extends StatelessWidget {
  const _TodayHeader({
    required this.isToday,
    required this.selectedDate,
    required this.onPrevious,
    required this.onNext,
    required this.onDateTap,
    required this.isConnected,
    required this.onDeviceTap,
  });

  final bool isToday;
  final DateTime selectedDate;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onDateTap;
  final bool isConnected;
  final VoidCallback onDeviceTap;

  String _formatDate() {
    if (isToday) return 'TODAY';
    final months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    return '${selectedDate.day} ${months[selectedDate.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFFEE3969),
                child: Text(
                  'AA',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              GestureDetector(
                onTap: onDateTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111520),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: onPrevious,
                        child: const Icon(Icons.chevron_left, size: 18),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: isToday ? null : onNext,
                        child: Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: isToday ? Colors.grey.shade700 : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: onDeviceTap,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isConnected 
                        ? Colors.green.withOpacity(0.2) 
                        : Colors.grey.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.watch,
                        color: isConnected ? Colors.green : Colors.grey,
                        size: 20,
                      ),
                      if (isConnected) ...[
                        const SizedBox(width: 4),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'PULSETRACK',
            style: TextStyle(
              fontSize: 16,
              letterSpacing: 8,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TripleMetricsRow extends StatelessWidget {
  const _TripleMetricsRow({
    required this.sleepScore,
    required this.recoveryScore,
    required this.strainScore,
    required this.onSleepTap,
    required this.onRecoveryTap,
    required this.onStrainTap,
  });

  final int sleepScore;
  final int recoveryScore;
  final double strainScore;
  final VoidCallback onSleepTap;
  final VoidCallback onRecoveryTap;
  final VoidCallback onStrainTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _MetricCircle(
          label: 'SLEEP',
          valueText: '$sleepScore%',
          progress: sleepScore / 100,
          color: const Color(0xFF6366F1),
          onTap: onSleepTap,
        ),
        _MetricCircle(
          label: 'RECOVERY',
          valueText: '$recoveryScore%',
          progress: recoveryScore / 100,
          color: _getRecoveryColor(recoveryScore),
          onTap: onRecoveryTap,
        ),
        _MetricCircle(
          label: 'STRAIN',
          valueText: strainScore.toStringAsFixed(1),
          progress: strainScore / 21,
          color: const Color(0xFF00E0FF),
          onTap: onStrainTap,
        ),
      ],
    );
  }

  Color _getRecoveryColor(int score) {
    if (score >= 70) return const Color(0xFF00D47E);
    if (score >= 40) return const Color(0xFFFFC857);
    return const Color(0xFFFF4B5C);
  }
}

class _MetricCircle extends StatelessWidget {
  const _MetricCircle({
    required this.label,
    required this.valueText,
    required this.progress,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String valueText;
  final double progress;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 4,
                  backgroundColor: Colors.grey.shade800,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
                Center(
                  child: Text(
                    valueText,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.1,
                ),
              ),
              const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
            ],
          ),
        ],
      ),
    );
  }
}

/// Info message card similar to WHOOP "Missing Data" banner
class _InfoMessageCard extends StatelessWidget {
  final String title;
  final String message;

  const _InfoMessageCard({
    required this.title,
    required this.message,
  });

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
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

/// Simple card used for Health Monitor / Stress Monitor row
class _SimpleCard extends StatelessWidget {
  final String label;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  const _SimpleCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(icon, size: 18, color: Colors.grey.shade400),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    description,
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
      ),
    );
  }
}

// Reusable small feature card (AGE / JOURNAL / MY PLAN row)
class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xFF00E0FF), size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Section title row with "+" action on the right (for "My Day")
class _SectionHeaderWithAction extends StatelessWidget {
  final String title;

  const _SectionHeaderWithAction({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.add,
            size: 20,
            color: Colors.black,
          ),
        ),
      ],
    );
  }
}

/// Today's activities card with two buttons (Add / Start Activity)
class _TodaysActivitiesCard extends StatelessWidget {
  final VoidCallback onAddActivity;
  final VoidCallback onStartActivity;

  const _TodaysActivitiesCard({
    required this.onAddActivity,
    required this.onStartActivity,
  });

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'TODAY\'S ACTIVITIES',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.4,
                  color: Colors.grey,
                ),
              ),
              Icon(Icons.open_in_full, size: 16, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onAddActivity,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade700),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'ADD ACTIVITY',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onStartActivity,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade700),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text(
                    'START ACTIVITY',
                    style: TextStyle(fontSize: 12),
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

// ============== MY DASHBOARD SECTION ==============
class _MyDashboardSection extends StatelessWidget {
  final HealthDataProvider provider;
  const _MyDashboardSection({required this.provider});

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'My Dashboard',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEC4899), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.edit, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    const Text(
                      'CUSTOMIZE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _DashboardMetricTile(
            icon: Icons.favorite,
            title: 'HEART RATE VARIABILITY',
            // Use normalized HRV score (0–100) for trend view when data available
            onTap: () {
              final hasHRV = provider.currentHRV != null && provider.currentHRV! > 0;
              if (!hasHRV) {
                _showInfoDialog(
                  context,
                  title: 'HRV ma\'lumotlari yetarli emas',
                  message:
                      'HRV ko\'rinishi uchun qurilma kamida 20–60 ta R–R interval (RR) ma\'lumotini yuborishi kerak.\n\n'
                      'Qurilmani taqib, kamida bir necha daqiqa yurish/yugurish bilan davom eting – shundan so\'ng HRV va Recovery metrikalari to\'la ishlaydi.',
                );
                return;
              }
              _openTrendView(context, 'HRV SCORE', provider.hrvScore);
            },
          ),
          _DashboardMetricTile(
            icon: Icons.monitor_heart,
            title: 'RESTING HEART RATE',
            onTap: () => _openTrendView(context, 'RESTING HR', provider.userProfile.restingHR.toDouble()),
          ),
          _DashboardMetricTile(
            icon: Icons.directions_walk,
            title: 'STEPS (BETA)',
            onTap: () => _openTrendView(context, 'STEPS', provider.todaySteps.toDouble()),
          ),
          _DashboardMetricTile(
            icon: Icons.favorite,
            title: 'HR ZONES 1-3 (WEEKLY)',
            onTap: () => _openTrendView(context, 'HR ZONES 1-3', 0.0),
          ),
          _DashboardMetricTile(
            icon: Icons.favorite,
            title: 'HR ZONES 4-5 (WEEKLY)',
            onTap: () => _openTrendView(context, 'HR ZONES 4-5', 0.0),
          ),
          _DashboardMetricTile(
            icon: Icons.directions_bike,
            title: 'VO₂ MAX',
            onTap: () => _openTrendView(context, 'VO₂ MAX', 0.0),
          ),
          _DashboardMetricTile(
            icon: Icons.local_fire_department,
            title: 'CALORIES',
            onTap: () => _openTrendView(context, 'CALORIES', provider.todayCalories),
          ),
        ],
      ),
    );
  }

  void _openTrendView(BuildContext context, String title, double value) {
    // Prefer real historical daily summaries if available
    final history = provider.dailyHistory;
    List<String> labels;
    List<double> values;

    if (history.isNotEmpty) {
      final recent = history.length > 7 ? history.sublist(history.length - 7) : history;
      labels = recent
          .map((d) => ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d.date.weekday - 1])
          .toList();

      values = recent.map((d) {
        final lower = title.toLowerCase();
        if (lower.contains('hrv')) {
          return provider.hrvScoreFromMs(d.avgHRV);
        } else if (lower.contains('resting')) {
          return d.restingHR.toDouble();
        } else if (lower.contains('steps')) {
          return d.steps.toDouble();
        } else if (lower.contains('calories')) {
          return d.calories;
        } else if (lower.contains('zones 1-3') || lower.contains('zones 4-5')) {
          return 0.0; // requires zone-time aggregation, can be added later
        } else if (lower.contains('vo₂') || lower.contains('vo2')) {
          return 0.0; // VO2 max not computed yet
        }
        return 0.0;
      }).toList();
    } else {
      // Fallback demo data if no history yet
      final now = DateTime.now();
      labels = List.generate(7, (i) {
        final date = now.subtract(Duration(days: 6 - i));
        final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return dayNames[date.weekday - 1];
      });
      values = List.generate(7, (i) => value);
    }
    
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

  void _showInfoDialog(BuildContext context,
      {required String title, required String message}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C2128),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          message,
          style: const TextStyle(color: Colors.grey, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tushunarli'),
          ),
        ],
      ),
    );
  }
}

class _DashboardMetricTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _DashboardMetricTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }
}

// ============== FEATURE CARD ==============
class _TonightSleepCard extends StatelessWidget {
  const _TonightSleepCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'Tonight\'s Sleep',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(Icons.chevron_right, size: 20, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'RECOMMENDED',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.bedtime, color: Color(0xFF6366F1), size: 18),
                          SizedBox(width: 6),
                          Text(
                            '22:30',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 40,
                  width: 1,
                  color: Colors.grey.shade800,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: const [
                      Text(
                        'ALARM',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(Icons.alarm, color: Color(0xFF00E0FF), size: 18),
                          SizedBox(width: 6),
                          Text(
                            '06:30',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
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

// ============== FEATURE CARD ==============
/// Bottom Stress Monitor card (no-data graph style)
class _HomeStressMonitorCard extends StatelessWidget {
  final String lastUpdatedText;
  final VoidCallback onTap;

  const _HomeStressMonitorCard({
    required this.lastUpdatedText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'STRESS MONITOR',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.4,
                    color: Colors.grey,
                  ),
                ),
                Icon(Icons.chevron_right, size: 18, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              lastUpdatedText,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade800),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.bar_chart, color: Colors.grey, size: 24),
                    SizedBox(height: 8),
                    Text(
                      'NO DATA',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom Strain & Recovery chart-style card
class _StrainRecoveryCard extends StatelessWidget {
  final double strainScore;
  final int recoveryScore;
  final VoidCallback onOpenDetails;

  const _StrainRecoveryCard({
    required this.strainScore,
    required this.recoveryScore,
    required this.onOpenDetails,
  });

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'STRAIN & RECOVERY',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.4,
                  color: Colors.grey,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.open_in_full, size: 18, color: Colors.grey),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: onOpenDetails,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strainScore.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00E0FF),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Strain',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${recoveryScore.clamp(0, 100)}%',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00D47E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Recovery',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Simple mini progress bar row to hint chart
          SizedBox(
            height: 48,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade800),
                    ),
                    child: CustomPaint(
                      painter: _MiniStrainRecoveryPainter(
                        strain: strainScore,
                        recovery: recoveryScore.toDouble(),
                      ),
                    ),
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

class _MiniStrainRecoveryPainter extends CustomPainter {
  final double strain;
  final double recovery;

  _MiniStrainRecoveryPainter({
    required this.strain,
    required this.recovery,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = Colors.grey.shade900
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      bgPaint,
    );

    final strainPaint = Paint()
      ..color = const Color(0xFF00E0FF)
      ..strokeWidth = 3;
    final recoveryPaint = Paint()
      ..color = const Color(0xFF00D47E)
      ..strokeWidth = 3;

    final strainNorm = (strain / 21.0).clamp(0.0, 1.0);
    final recoveryNorm = (recovery / 100.0).clamp(0.0, 1.0);

    final midY = size.height / 2;
    canvas.drawLine(
      Offset(8, midY - 4),
      Offset(8 + (size.width - 16) * strainNorm, midY - 4),
      strainPaint,
    );
    canvas.drawLine(
      Offset(8, midY + 4),
      Offset(8 + (size.width - 16) * recoveryNorm, midY + 4),
      recoveryPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

