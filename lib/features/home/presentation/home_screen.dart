import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/health_data_provider.dart';
import '../../../core/services/health_metrics_service.dart';
import '../../../core/widgets/metric_lock_overlay.dart';
import '../../../core/services/metric_unlock_service.dart';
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
              surface: Color(0xFF10141A),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF10141A),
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
                          daysOfData: provider.daysOfData,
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

                        // Missing data / info card – only show when disconnected
                        if (!isConnected) ...[
                          _InfoMessageCard(
                            title: 'Missing Data',
                            message: provider.daysOfData == 0
                                ? 'Connect your device to start collecting data and unlock personalized insights!'
                                : provider.daysOfData < 3
                                    ? 'Keep wearing your device – ${3 - provider.daysOfData} more day${3 - provider.daysOfData == 1 ? '' : 's'} until Recovery & Strain unlock.'
                                    : 'Device disconnected. Reconnect so you don\'t miss out on your full week of personalized insights!',
                          ),
                          const SizedBox(height: 20),
                        ],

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
                                description: isConnected
                                    ? _stressLabel(provider.currentStressLevel)
                                    : 'No Data Available',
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
                                icon: Icons.hourglass_bottom_rounded,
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
                                icon: Icons.edit_note_rounded,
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
                                icon: Icons.tune_rounded,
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
                          stressLevel: provider.currentStressLevel,
                          isConnected: provider.isConnected,
                          lastUpdatedText: 'Last updated ${TimeOfDay.now().format(context)}',
                          onTap: () => _showStressDialog(context, provider),
                        ),
                        const SizedBox(height: 16),

                        // Bottom Strain & Recovery chart section
                        _StrainRecoveryCard(
                          strainScore: strainScore,
                          recoveryScore: recoveryScore,
                          daysOfData: provider.daysOfData,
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
        backgroundColor: const Color(0xFF10141A),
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

  /// Returns a human-readable stress label from 0-100 score (WHOOP zones)
  String _stressLabel(int score) {
    if (score <= 0) return 'No Data Available';
    if (score <= 25) return 'Relaxed · $score%';
    if (score <= 50) return 'Normal · $score%';
    if (score <= 75) return 'Elevated · $score%';
    return 'High · $score%';
  }

  void _showStressDialog(BuildContext context, HealthDataProvider provider) {
    // Real stress score from HealthAlgorithmService (0-100)
    final rawScore = provider.currentStressLevel;
    final double stressLevel = rawScore > 0 ? rawScore / 100.0 : 0.35;

    String stressText;
    Color stressColor;
    if (rawScore <= 25) {
      stressText = 'Stress darajangiz juda past (Relaxed)';
      stressColor = const Color(0xFF10B981);
    } else if (rawScore <= 50) {
      stressText = 'Stress darajangiz normal';
      stressColor = const Color(0xFF10B981);
    } else if (rawScore <= 75) {
      stressText = 'Stress darajangiz o\'rtacha (Elevated)';
      stressColor = const Color(0xFFF59E0B);
    } else {
      stressText = 'Stress darajangiz yuqori (High)';
      stressColor = const Color(0xFFEF4444);
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF10141A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.bolt, color: Color(0xFFFFC857)),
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
      backgroundColor: const Color(0xFF10141A),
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

/// WHOOP-style live heart rate banner
class _LiveHRBanner extends StatelessWidget {
  final int hr;
  final double? hrv;
  
  const _LiveHRBanner({required this.hr, this.hrv});
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1A1A1A)),
      ),
      child: Row(
        children: [
          // Pulsing heart icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.favorite, color: Color(0xFFEF4444), size: 20),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF00D47E),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'LIVE',
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 2,
                      color: Color(0xFF00D47E),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$hr',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'BPM',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF666666),
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          if (hrv != null && hrv! > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  const Text(
                    'HRV',
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 1.5,
                      color: Color(0xFF666666),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hrv!.toStringAsFixed(0),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Avatar
              GestureDetector(
                onTap: onDeviceTap,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isConnected
                          ? const Color(0xFF00D47E)
                          : const Color(0xFF333333),
                      width: 2,
                    ),
                  ),
                  child: const CircleAvatar(
                    radius: 16,
                    backgroundColor: Color(0xFF1A1A1A),
                    child: Text(
                      'A',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              // Date navigator
              GestureDetector(
                onTap: onDateTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: onPrevious,
                        child: const Icon(Icons.chevron_left, size: 18, color: Colors.white70),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatDate(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: isToday ? null : onNext,
                        child: Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: isToday ? const Color(0xFF333333) : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Device status
              GestureDetector(
                onTap: onDeviceTap,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.watch_rounded,
                        color: isConnected
                            ? const Color(0xFF00D47E)
                            : const Color(0xFF666666),
                        size: 18,
                      ),
                      if (isConnected) ...[
                        const SizedBox(width: 4),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFF00D47E),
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
    required this.daysOfData,
    required this.onSleepTap,
    required this.onRecoveryTap,
    required this.onStrainTap,
  });

  final int sleepScore;
  final int recoveryScore;
  final double strainScore;
  final int daysOfData;
  final VoidCallback onSleepTap;
  final VoidCallback onRecoveryTap;
  final VoidCallback onStrainTap;

  @override
  Widget build(BuildContext context) {
    // WHOOP layout: Sleep (left) — Recovery (center, HERO) — Strain (right)
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Sleep – 14 kun (smaller side circle)
          MetricLockMini(
            daysCollected: daysOfData,
            requiredDays: MetricUnlockService.kSleepCoachDays,
            metricName: 'Sleep',
            metricDescription: 'Shaxsiylashtirilgan uyqu tavsiyalari 14 kunlik ma\'lumot asosida hisoblanadi. Qurilmangizni kiyib turing.',
            borderRadius: BorderRadius.circular(60),
            child: _MetricCircle(
              label: 'SLEEP',
              valueText: daysOfData >= MetricUnlockService.kSleepCoachDays
                  ? '$sleepScore%'
                  : '--',
              progress: daysOfData >= MetricUnlockService.kSleepCoachDays
                  ? sleepScore / 100
                  : 0,
              color: const Color(0xFF6366F1),
              onTap: onSleepTap,
            ),
          ),
          // Recovery – 1 kun (CENTER hero circle – bigger)
          MetricLockMini(
            daysCollected: daysOfData,
            requiredDays: MetricUnlockService.kRecoveryDays,
            metricName: 'Recovery',
            metricDescription: 'Birinchi to\'liq uyqudan keyin Recovery ko\'rsatkichi ochiladi. HRV, RHR va uyqu asosida hisoblanadi.',
            borderRadius: BorderRadius.circular(60),
            child: _MetricCircle(
              label: 'RECOVERY',
              valueText: daysOfData >= MetricUnlockService.kRecoveryDays
                  ? '$recoveryScore%'
                  : '--',
              progress: daysOfData >= MetricUnlockService.kRecoveryDays
                  ? recoveryScore / 100
                  : 0,
              color: _getRecoveryColor(recoveryScore),
              onTap: onRecoveryTap,
              isHero: true,
            ),
          ),
          // Strain – 0 kun (darhol, smaller side circle)
          MetricLockMini(
            daysCollected: daysOfData,
            requiredDays: MetricUnlockService.kStrainDays,
            metricName: 'Strain',
            metricDescription: 'Kunlik kardiovaskular yuklanma. Qurilma kiyilgandan boshlab real vaqtda hisoblanadi.',
            borderRadius: BorderRadius.circular(60),
            child: _MetricCircle(
              label: 'STRAIN',
              valueText: daysOfData >= MetricUnlockService.kStrainDays
                  ? strainScore.toStringAsFixed(1)
                  : '--',
              progress: daysOfData >= MetricUnlockService.kStrainDays
                  ? strainScore / 21
                  : 0,
              color: const Color(0xFF00E0FF),
              onTap: onStrainTap,
            ),
          ),
        ],
      ),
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
    this.isHero = false,
  });

  final String label;
  final String valueText;
  final double progress;
  final Color color;
  final VoidCallback onTap;
  final bool isHero;

  @override
  Widget build(BuildContext context) {
    final size = isHero ? 120.0 : 90.0;
    final strokeW = isHero ? 7.0 : 5.0;
    final fontSize = isHero ? 24.0 : 18.0;
    final labelSize = isHero ? 10.0 : 9.0;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: size + 8,
            height: size + 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: progress > 0
                  ? [
                      BoxShadow(
                        color: color.withOpacity(0.25),
                        blurRadius: isHero ? 20 : 12,
                        spreadRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Background track
                    CircularProgressIndicator(
                      value: 1.0,
                      strokeWidth: strokeW,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF1A1A1A),
                      ),
                    ),
                    // Colored progress
                    CircularProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      strokeWidth: strokeW,
                      backgroundColor: Colors.transparent,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Text(
                        valueText,
                        style: TextStyle(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: isHero ? 10 : 8),
          Text(
            label,
            style: TextStyle(
              fontSize: labelSize,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
              color: const Color(0xFF888888),
            ),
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

/// WHOOP-style compact card for Health Monitor / Stress Monitor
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF888888),
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF444444)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: const Color(0xFF888888)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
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

/// WHOOP-style feature card (AGE / JOURNAL / MY PLAN)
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A1A1A), width: 0.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
                color: Color(0xFF888888),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// WHOOP-style section header
class _SectionHeaderWithAction extends StatelessWidget {
  final String title;

  const _SectionHeaderWithAction({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: Color(0xFF888888),
          ),
        ),
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.add,
            size: 18,
            color: Colors.black,
          ),
        ),
      ],
    );
  }
}

/// WHOOP-style today's activities card
class _TodaysActivitiesCard extends StatelessWidget {
  final VoidCallback onAddActivity;
  final VoidCallback onStartActivity;

  const _TodaysActivitiesCard({
    required this.onAddActivity,
    required this.onStartActivity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1A1A1A), width: 0.5),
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
                  fontSize: 10,
                  letterSpacing: 2,
                  color: Color(0xFF666666),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(Icons.open_in_full_rounded, size: 14, color: Color(0xFF444444)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onAddActivity,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.add, size: 16, color: Colors.white70),
                        SizedBox(width: 6),
                        Text(
                          'ADD',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: onStartActivity,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.play_arrow_rounded, size: 18, color: Colors.black),
                        SizedBox(width: 4),
                        Text(
                          'START',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1A1A1A), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'MY DASHBOARD',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                  color: Color(0xFF888888),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.edit_outlined, size: 12, color: Color(0xFF888888)),
                    SizedBox(width: 4),
                    Text(
                      'EDIT',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF888888),
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _DashboardMetricTile(
            icon: Icons.show_chart,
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
            icon: Icons.stacked_bar_chart,
            title: 'HR ZONES 1-3 (WEEKLY)',
            onTap: () => _openTrendView(context, 'HR ZONES 1-3', 0.0),
          ),
          _DashboardMetricTile(
            icon: Icons.whatshot,
            title: 'HR ZONES 4-5 (WEEKLY)',
            onTap: () => _openTrendView(context, 'HR ZONES 4-5', 0.0),
          ),
          _DashboardMetricTile(
            icon: Icons.speed,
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
        backgroundColor: const Color(0xFF10141A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        content: Text(
          message,
          style: const TextStyle(color: Color(0xFF888888), fontSize: 13),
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
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: const Color(0xFF1A1A1A),
              ),
              child: Icon(icon, color: const Color(0xFF666666), size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF444444), size: 18),
          ],
        ),
      ),
    );
  }
}

// ============== TONIGHT'S SLEEP CARD ==============
class _TonightSleepCard extends StatelessWidget {
  const _TonightSleepCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A1A1A), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'TONIGHT\'S SLEEP',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                    color: Color(0xFF666666),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF444444)),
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
                          fontSize: 9,
                          letterSpacing: 1.5,
                          color: Color(0xFF666666),
                          fontWeight: FontWeight.w600,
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

/// WHOOP-style Stress Monitor card
class _HomeStressMonitorCard extends StatelessWidget {
  final int stressLevel;
  final bool isConnected;
  final String lastUpdatedText;
  final VoidCallback onTap;

  const _HomeStressMonitorCard({
    required this.stressLevel,
    required this.isConnected,
    required this.lastUpdatedText,
    required this.onTap,
  });

  Color get _stressColor {
    if (stressLevel <= 25) return const Color(0xFF00D47E);
    if (stressLevel <= 50) return const Color(0xFF00D47E);
    if (stressLevel <= 75) return const Color(0xFFFFC857);
    return const Color(0xFFFF4B5C);
  }

  String get _stressZone {
    if (stressLevel <= 25) return 'RELAXED';
    if (stressLevel <= 50) return 'NORMAL';
    if (stressLevel <= 75) return 'ELEVATED';
    return 'HIGH';
  }

  @override
  Widget build(BuildContext context) {
    final hasData = isConnected && stressLevel > 0;
    final progress = (stressLevel / 100.0).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A1A1A), width: 0.5),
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
                    fontSize: 10,
                    letterSpacing: 2,
                    color: Color(0xFF666666),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF444444)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              lastUpdatedText,
              style: const TextStyle(fontSize: 11, color: Color(0xFF444444)),
            ),
            const SizedBox(height: 14),
            if (!hasData)
              Container(
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: const Color(0xFF1A1A1A),
                ),
                child: const Center(
                  child: Text(
                    'NO DATA',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF444444),
                      letterSpacing: 1,
                    ),
                  ),
                ),
              )
            else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$stressLevel',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w300,
                      color: _stressColor,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      _stressZone,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _stressColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF00D47E),
                            Color(0xFFFFC857),
                            Color(0xFFFF4B5C),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      bottom: 0,
                      child: FractionallySizedBox(
                        alignment: Alignment.centerRight,
                        widthFactor: 1.0 - progress,
                        child: Container(color: Colors.black.withOpacity(0.7)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Relaxed', style: TextStyle(fontSize: 9, color: Color(0xFF444444))),
                  Text('High', style: TextStyle(fontSize: 9, color: Color(0xFF444444))),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// WHOOP-style Strain & Recovery card
class _StrainRecoveryCard extends StatelessWidget {
  final double strainScore;
  final int recoveryScore;
  final int daysOfData;
  final VoidCallback onOpenDetails;

  const _StrainRecoveryCard({
    required this.strainScore,
    required this.recoveryScore,
    required this.daysOfData,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpenDetails,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A1A1A), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'STRAIN & RECOVERY',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 2,
                    color: Color(0xFF666666),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(Icons.open_in_full_rounded, size: 14, color: Color(0xFF444444)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                MetricLockMini(
                  daysCollected: daysOfData,
                  requiredDays: MetricUnlockService.kStrainDays,
                  metricName: 'Strain',
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00E0FF).withOpacity(0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          daysOfData >= MetricUnlockService.kStrainDays
                              ? strainScore.toStringAsFixed(1)
                              : '--',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w300,
                            color: Color(0xFF00E0FF),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'STRAIN',
                          style: TextStyle(fontSize: 9, color: Color(0xFF666666), letterSpacing: 1),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                MetricLockMini(
                  daysCollected: daysOfData,
                  requiredDays: MetricUnlockService.kRecoveryDays,
                  metricName: 'Recovery',
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00D47E).withOpacity(0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          daysOfData >= MetricUnlockService.kRecoveryDays
                              ? '${recoveryScore.clamp(0, 100)}%'
                              : '--',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w300,
                            color: Color(0xFF00D47E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'RECOVERY',
                          style: TextStyle(fontSize: 9, color: Color(0xFF666666), letterSpacing: 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Mini chart hint
            SizedBox(
              height: 40,
              child: CustomPaint(
                size: const Size(double.infinity, 40),
                painter: _MiniStrainRecoveryPainter(
                  strain: strainScore,
                  recovery: recoveryScore.toDouble(),
                ),
              ),
            ),
          ],
        ),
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
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)),
      bgPaint,
    );

    final strainPaint = Paint()
      ..color = const Color(0xFF00E0FF)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final recoveryPaint = Paint()
      ..color = const Color(0xFF00D47E)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final strainNorm = (strain / 21.0).clamp(0.0, 1.0);
    final recoveryNorm = (recovery / 100.0).clamp(0.0, 1.0);

    final midY = size.height / 2;
    canvas.drawLine(
      Offset(8, midY - 5),
      Offset(8 + (size.width - 16) * strainNorm, midY - 5),
      strainPaint,
    );
    canvas.drawLine(
      Offset(8, midY + 5),
      Offset(8 + (size.width - 16) * recoveryNorm, midY + 5),
      recoveryPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

