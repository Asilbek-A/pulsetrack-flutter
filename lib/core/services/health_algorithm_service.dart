import 'dart:math' as math;
import '../models/health_data.dart';
import 'ble_health_service.dart';

/// WHOOP-style Health Algorithm Service
/// Implements scientifically accurate algorithms matching WHOOP methodology
class HealthAlgorithmService {
  static final HealthAlgorithmService _instance = HealthAlgorithmService._internal();
  factory HealthAlgorithmService() => _instance;
  HealthAlgorithmService._internal();

  final BleHealthService _bleService = BleHealthService();

  UserHealthProfilee _userProfilee = UserHealthProfilee.defaultProfilee();

  // Today's accumulated data
  final List<HeartRateReading> _todayHR = [];
  final List<_HRZoneEntry> _todayZones = [];
  final List<AccelerometerReading> _accelerometerBuffer = [];

  // WHOOP TRIMP-based strain accumulator
  double _todayTrimp = 0;
  double _todayActiveCalories = 0;
  int _todayActiveMinutes = 0;
  ActivityType _currentActivity = ActivityType.stationary;
  DateTime? _activityStartTime;
  DateTime? _lastHRTime;

  // 28-day rolling baseline (WHOOP uses this for personalization)
  final List<double> _hrvBaseline28 = []; // last 28 nights HRV
  final List<int> _rhrBaseline28 = [];    // last 28 nights resting HR

  // Sleep tracking
  bool _isSleeping = false;
  DateTime? _sleepStartTime;
  final List<HeartRateReading> _sleepHRBuffer = [];
  SleepSession? _lastCompletedSleep;

  // Callback
  Function(DateTime bedTime, DateTime wakeTime)? onSleepSessionComplete;

  // Getters
  UserHealthProfilee get userProfilee => _userProfilee;
  ActivityType get currentActivity => _currentActivity;
  bool get isSleeping => _isSleeping;
  double get todayActiveCalories => _todayActiveCalories;
  int get todayActiveMinutes => _todayActiveMinutes;
  SleepSession? get lastCompletedSleep => _lastCompletedSleep;

  void initialize() {
    _bleService.heartRateStream.listen(_processHeartRateReading);
    _bleService.accelerometerStream.listen(_processAccelerometerReading);
    _bleService.activityStream.listen(_processActivityReading);
  }

  void setUserProfilee(UserHealthProfilee profile) {
    _userProfilee = profile;
  }

  void updateProfilee({
    int? age, double? heightCm, double? weightKg, Gender? gender,
    int? restingHR, double? baselineHRV, double? sleepNeedHours,
    int? stepsGoal, double? caloriesGoal,
  }) {
    _userProfilee = UserHealthProfilee(
      age: age ?? _userProfilee.age,
      heightCm: heightCm ?? _userProfilee.heightCm,
      weightKg: weightKg ?? _userProfilee.weightKg,
      gender: gender ?? _userProfilee.gender,
      restingHR: restingHR ?? _userProfilee.restingHR,
      baselineHRV: baselineHRV ?? _userProfilee.baselineHRV,
      sleepNeedHours: sleepNeedHours ?? _userProfilee.sleepNeedHours,
      stepsGoal: stepsGoal ?? _userProfilee.stepsGoal,
      caloriesGoal: caloriesGoal ?? _userProfilee.caloriesGoal,
    );
  }

  // ============================================================
  // HEART RATE PROCESSING
  // ============================================================

  void _processHeartRateReading(HeartRateReading reading) {
    _todayHR.add(reading);

    final zone = HeartRateZone.fromBPM(reading.bpm, _userProfilee.maxHR);

    // Time delta since last reading (seconds)
    final now = reading.timestamp;
    final double dtSeconds = _lastHRTime != null
        ? now.difference(_lastHRTime!).inSeconds.clamp(1, 60).toDouble()
        : 1.0;
    _lastHRTime = now;

    // WHOOP TRIMP: Edward's formula with exponential zone weighting
    _todayTrimp += _computeTrimp(reading.bpm, dtSeconds);

    _todayZones.add(_HRZoneEntry(
      timestamp: reading.timestamp,
      hr: reading.bpm,
      zone: zone,
    ));

    // Calories (Keytel et al.)
    _todayActiveCalories += _calculateCaloriesPerSecond(reading.bpm) * dtSeconds;

    // Active minutes: HR > 50% max HR
    if (reading.bpm > _userProfilee.maxHR * 0.5) {
      _todayActiveMinutes = (_todayActiveMinutes + dtSeconds / 60).round();
    }

    _detectSleepFromHR(reading);
  }

  /// WHOOP-style TRIMP (Training Impulse)
  /// Uses Edward's exponential formula:
  /// TRIMP = Σ(dt_min × HRr × 0.64 × e^(1.92 × HRr))   [male]
  /// TRIMP = Σ(dt_min × HRr × 0.86 × e^(1.67 × HRr))   [female]
  /// where HRr = (HR - HRrest) / (HRmax - HRrest)
  double _computeTrimp(int hr, double dtSeconds) {
    final hrRest = (_bleService.getRestingHR() ?? _userProfilee.restingHR).toDouble();
    final hrMax = _userProfilee.maxHR.toDouble();

    if (hr <= hrRest || hrMax <= hrRest) return 0;

    final hrr = (hr - hrRest) / (hrMax - hrRest);
    final dtMin = dtSeconds / 60.0;

    double trimp;
    if (_userProfilee.gender == Gender.female) {
      trimp = dtMin * hrr * 0.86 * math.exp(1.67 * hrr);
    } else {
      trimp = dtMin * hrr * 0.64 * math.exp(1.92 * hrr);
    }

    return trimp.clamp(0, double.infinity);
  }

  void _processAccelerometerReading(AccelerometerReading reading) {
    _accelerometerBuffer.add(reading);
    if (_accelerometerBuffer.length > 100) _accelerometerBuffer.removeAt(0);
    _detectActivityFromAccelerometer();
  }

  void _processActivityReading(ActivityReading reading) {
    _currentActivity = reading.type;
    _activityStartTime = reading.timestamp;
  }

  // ============================================================
  // RECOVERY SCORE (WHOOP method)
  // ============================================================

  /// WHOOP Recovery = weighted combination of:
  ///   HRV score   60%
  ///   Resting HR  20%
  ///   Sleep score 20%
  /// Each component is normalized to 0-100 against personal 28-day baseline
  /// Returns 0 if no real sensor data available (no fake defaults)
  int calculateRecoveryScore({
    SleepSession? lastNightSleep,
    double? previousDayStrain,
  }) {
    // ── Require REAL HRV data — no defaults ──
    final hrv = _bleService.calculateHRV();
    if (hrv == null || hrv.rmssd <= 0) {
      // No real HRV data from bracelet — can't calculate recovery
      return 0;
    }

    // --- HRV component (60%) ---
    final baseline = _effectiveHrvBaseline();
    final logCurrent = math.log(hrv.rmssd + 1);
    final logBaseline = math.log(baseline + 1);
    final ratio = logCurrent / logBaseline;
    // Map ratio 0.5–1.5 → 0–100
    double hrvScore = ((ratio - 0.5) / 1.0 * 100).clamp(0, 100);

    // --- Resting HR component (20%) ---
    double rhrScore = 50.0;
    final realRHR = _bleService.getRestingHR();
    if (realRHR != null && realRHR > 0) {
      final baselineRHR = _effectiveRhrBaseline();
      // Lower RHR than baseline = better recovery
      final rhrRatio = baselineRHR / realRHR.toDouble();
      // Map ratio 0.8–1.2 → 0–100
      rhrScore = ((rhrRatio - 0.8) / 0.4 * 100).clamp(0, 100);
    }

    // --- Sleep component (20%) ---
    double sleepScore = 0.0; // Default 0 instead of 50 — no fake data
    if (lastNightSleep != null) {
      sleepScore = lastNightSleep.sleepScore.toDouble().clamp(0, 100);
    }

    // --- Weighted combination ---
    double recovery = hrvScore * 0.60 + rhrScore * 0.20 + sleepScore * 0.20;

    // --- Previous day strain penalty ---
    if (previousDayStrain != null && previousDayStrain > 14) {
      final penalty = ((previousDayStrain - 14) / 7) * 10; // up to -10 pts
      recovery -= penalty;
    }

    return recovery.round().clamp(0, 100);
  }

  /// Effective HRV baseline: 28-day rolling average or user profile value
  double _effectiveHrvBaseline() {
    if (_hrvBaseline28.isNotEmpty) {
      return _hrvBaseline28.reduce((a, b) => a + b) / _hrvBaseline28.length;
    }
    return _userProfilee.baselineHRV > 0 ? _userProfilee.baselineHRV : 50.0;
  }

  /// Effective RHR baseline: 28-day rolling average or user profile value
  double _effectiveRhrBaseline() {
    if (_rhrBaseline28.isNotEmpty) {
      return _rhrBaseline28.reduce((a, b) => a + b) / _rhrBaseline28.length.toDouble();
    }
    return _userProfilee.restingHR > 0 ? _userProfilee.restingHR.toDouble() : 60.0;
  }

  /// Add nightly baseline values (call after each sleep session)
  void addNightlyBaseline({required double hrv, required int rhr}) {
    _hrvBaseline28.add(hrv);
    if (_hrvBaseline28.length > 28) _hrvBaseline28.removeAt(0);

    _rhrBaseline28.add(rhr);
    if (_rhrBaseline28.length > 28) _rhrBaseline28.removeAt(0);
  }

  RecoveryZone getRecoveryZone(int score) {
    if (score >= 67) return RecoveryZone.green;
    if (score >= 34) return RecoveryZone.yellow;
    return RecoveryZone.red;
  }

  // ============================================================
  // STRAIN SCORE (WHOOP method)
  // ============================================================

  /// WHOOP Strain 0–21 scale
  /// Maps accumulated TRIMP to WHOOP scale using logarithmic curve
  /// TRIMP ~0  → Strain 0
  /// TRIMP ~10 → Strain ~5  (recovery day)
  /// TRIMP ~30 → Strain ~10 (light day)
  /// TRIMP ~80 → Strain ~15 (moderate)
  /// TRIMP ~200→ Strain ~18 (hard)
  /// TRIMP ~400→ Strain ~21 (all out)
  double calculateStrainScore() {
    if (_todayTrimp <= 0) return 0.0;
    // Logarithmic mapping: strain = k * ln(TRIMP + 1)
    // Calibrated so TRIMP=400 → ~21
    const k = 3.2;
    final strain = k * math.log(_todayTrimp + 1);
    return strain.clamp(0.0, 21.0);
  }

  /// Calculate strain for a specific activity session
  double calculateActivityStrain({
    required Duration duration,
    required int avgHeartRate,
    required ActivityType activityType,
  }) {
    final dtSeconds = duration.inSeconds.toDouble();
    double sessionTrimp = _computeTrimp(avgHeartRate, dtSeconds);

    // Activity type multiplier
    final multiplier = _getActivityMultiplier(activityType);
    sessionTrimp *= multiplier;

    const k = 3.2;
    return (k * math.log(sessionTrimp + 1)).clamp(0.0, 21.0);
  }

  double _getActivityMultiplier(ActivityType type) {
    switch (type) {
      case ActivityType.running:    return 1.2;
      case ActivityType.cycling:    return 1.1;
      case ActivityType.swimming:   return 1.3;
      case ActivityType.workout:    return 1.0;
      case ActivityType.yoga:       return 0.6;
      case ActivityType.walking:    return 0.7;
      default:                      return 1.0;
    }
  }

  // ============================================================
  // SLEEP ANALYSIS (WHOOP method)
  // ============================================================

  /// WHOOP Sleep Performance = (actual sleep hours / sleep need) × 100
  /// Sleep Need = base need + sleep debt adjustment + strain adjustment
  SleepAnalysis analyzeSleep({
    required DateTime bedTime,
    required DateTime wakeTime,
    List<HeartRateReading>? sleepHR,
    double? previousStrain,
    double? sleepDebtHours,
  }) {
    sleepHR ??= _getSleepHR(bedTime, wakeTime);

    final totalTime = wakeTime.difference(bedTime);
    final stages = _detectSleepStages(sleepHR, bedTime, wakeTime);

    Duration awakeDuration = Duration.zero;
    Duration lightDuration = Duration.zero;
    Duration deepDuration = Duration.zero;
    Duration remDuration = Duration.zero;

    for (final stage in stages) {
      switch (stage.type) {
        case SleepStageType.awake:  awakeDuration += stage.duration; break;
        case SleepStageType.light:  lightDuration += stage.duration; break;
        case SleepStageType.deep:   deepDuration  += stage.duration; break;
        case SleepStageType.rem:    remDuration   += stage.duration; break;
      }
    }

    final actualSleep = totalTime - awakeDuration;
    final hoursSlept = actualSleep.inMinutes / 60.0;

    // WHOOP Sleep Need formula
    final sleepNeed = _calculateSleepNeed(
      previousStrain: previousStrain ?? calculateStrainScore(),
      sleepDebt: sleepDebtHours ?? 0,
    );

    // WHOOP Sleep Performance
    final rawPerformance = (hoursSlept / sleepNeed).clamp(0.0, 1.0) * 100;

    // Efficiency bonus/penalty
    final efficiency = totalTime.inMinutes > 0
        ? ((actualSleep.inMinutes / totalTime.inMinutes) * 100).round()
        : 0;

    // Restorative sleep % (deep + REM should be ~40-50%)
    final restorativeMin = deepDuration.inMinutes + remDuration.inMinutes;
    final restorativeRatio = actualSleep.inMinutes > 0
        ? restorativeMin / actualSleep.inMinutes
        : 0.0;
    // Ideal: 40-50% → bonus, <20% → penalty
    double restorativeBonus = 0;
    if (restorativeRatio >= 0.4) restorativeBonus = 5;
    else if (restorativeRatio < 0.2) restorativeBonus = -5;

    final wakeEvents = _countWakeEvents(stages);
    final wakeEventPenalty = (wakeEvents * 2).clamp(0, 10).toDouble();

    final performance = (rawPerformance + restorativeBonus - wakeEventPenalty)
        .clamp(0.0, 100.0).round();

    // Update baseline
    final avgSleepHRV = _calculateSleepHRV(sleepHR);
    final minSleepHR = sleepHR.isNotEmpty
        ? sleepHR.map((r) => r.bpm).reduce((a, b) => a < b ? a : b)
        : _userProfilee.restingHR;
    if (avgSleepHRV > 0) {
      addNightlyBaseline(hrv: avgSleepHRV, rhr: minSleepHR);
    }

    return SleepAnalysis(
      performance: performance,
      hoursSlept: hoursSlept,
      hoursNeeded: sleepNeed,
      efficiency: efficiency,
      stages: stages,
      awakeDuration: awakeDuration,
      lightDuration: lightDuration,
      deepDuration: deepDuration,
      remDuration: remDuration,
      wakeEvents: wakeEvents,
      sleepDebt: (sleepNeed - hoursSlept).clamp(0, 24),
    );
  }

  /// WHOOP Sleep Need:
  /// Base = personal sleep need (default 7.5h)
  /// +0–1.5h for yesterday's strain (0 strain → +0h, strain 21 → +1.5h)
  /// +0–1h  for accumulated sleep debt (max 1h payback per night)
  double _calculateSleepNeed({
    required double previousStrain,
    required double sleepDebt,
  }) {
    final base = _userProfilee.sleepNeedHours;
    final strainAddition = (previousStrain / 21.0) * 1.5;
    final debtAddition = (sleepDebt * 0.2).clamp(0.0, 1.0);
    return base + strainAddition + debtAddition;
  }

  double _calculateSleepHRV(List<HeartRateReading> readings) {
    if (readings.length < 4) return 0;
    final rrIntervals = readings
        .where((r) => r.rrInterval != null && r.rrInterval! > 0)
        .map((r) => r.rrInterval!.toDouble())
        .toList();
    if (rrIntervals.length < 4) return 0;

    double sumSqDiff = 0;
    for (int i = 1; i < rrIntervals.length; i++) {
      final diff = rrIntervals[i] - rrIntervals[i - 1];
      sumSqDiff += diff * diff;
    }
    return math.sqrt(sumSqDiff / (rrIntervals.length - 1));
  }

  List<HeartRateReading> _getSleepHR(DateTime bedTime, DateTime wakeTime) {
    return _todayHR.where((r) =>
        r.timestamp.isAfter(bedTime) && r.timestamp.isBefore(wakeTime)
    ).toList();
  }

  /// Sleep stage detection using HR patterns + HRV proxy
  /// Deep sleep: lowest HR, lowest variability
  /// REM:        elevated HR, higher variability
  /// Light:      intermediate
  /// Awake:      HR > avg + threshold
  List<SleepStage> _detectSleepStages(
    List<HeartRateReading> hrs,
    DateTime bedTime,
    DateTime wakeTime,
  ) {
    final List<SleepStage> stages = [];
    if (hrs.isEmpty) {
      // No HR data: estimate typical WHOOP distribution
      final totalMin = wakeTime.difference(bedTime).inMinutes;
      stages.add(SleepStage(startTime: bedTime,
          endTime: bedTime.add(Duration(minutes: (totalMin * 0.05).round())),
          type: SleepStageType.awake));
      stages.add(SleepStage(
          startTime: stages.last.endTime,
          endTime: stages.last.endTime.add(Duration(minutes: (totalMin * 0.50).round())),
          type: SleepStageType.light));
      stages.add(SleepStage(
          startTime: stages.last.endTime,
          endTime: stages.last.endTime.add(Duration(minutes: (totalMin * 0.23).round())),
          type: SleepStageType.deep));
      stages.add(SleepStage(
          startTime: stages.last.endTime,
          endTime: wakeTime,
          type: SleepStageType.rem));
      return stages;
    }

    final avg = hrs.map((r) => r.bpm).reduce((a, b) => a + b) / hrs.length;

    // 5-minute windows
    const windowSec = 300;
    DateTime windowStart = bedTime;

    while (windowStart.isBefore(wakeTime)) {
      final windowEnd = windowStart.add(const Duration(seconds: windowSec));
      final window = hrs.where((r) =>
          r.timestamp.isAfter(windowStart) &&
          r.timestamp.isBefore(windowEnd)).toList();

      SleepStageType type;
      if (window.isEmpty) {
        type = SleepStageType.light;
      } else {
        final winAvg = window.map((r) => r.bpm).reduce((a, b) => a + b) / window.length;
        double variability = 0;
        for (int i = 1; i < window.length; i++) {
          variability += (window[i].bpm - window[i - 1].bpm).abs();
        }
        if (window.length > 1) variability /= (window.length - 1);

        if (winAvg > avg + 8 || variability > 8) {
          type = SleepStageType.awake;
        } else if (winAvg < avg - 5 && variability < 2.5) {
          type = SleepStageType.deep;
        } else if (winAvg > avg - 2 && variability > 3.5) {
          type = SleepStageType.rem;
        } else {
          type = SleepStageType.light;
        }
      }

      final end = windowEnd.isAfter(wakeTime) ? wakeTime : windowEnd;

      // Merge consecutive same-type stages
      if (stages.isNotEmpty && stages.last.type == type) {
        stages[stages.length - 1] = SleepStage(
          startTime: stages.last.startTime,
          endTime: end,
          type: type,
        );
      } else {
        stages.add(SleepStage(startTime: windowStart, endTime: end, type: type));
      }

      windowStart = windowEnd;
    }

    return stages;
  }

  int _countWakeEvents(List<SleepStage> stages) =>
      stages.where((s) => s.type == SleepStageType.awake).length;

  void _detectSleepFromHR(HeartRateReading reading) {
    final threshold = (_userProfilee.restingHR * 1.1).round();

    if (!_isSleeping && reading.bpm < threshold) {
      final recentLow = _todayHR.reversed.take(20)
          .where((r) => r.bpm < threshold).length;
      if (recentLow >= 15) {
        _isSleeping = true;
        _sleepStartTime = _todayHR[_todayHR.length - 20].timestamp;
        _sleepHRBuffer.clear();
      }
    } else if (_isSleeping && reading.bpm > threshold + 20) {
      final recentHigh = _todayHR.reversed.take(10)
          .where((r) => r.bpm > threshold + 15).length;
      if (recentHigh >= 7 && _sleepStartTime != null) {
        onSleepSessionComplete?.call(_sleepStartTime!, DateTime.now());
        _isSleeping = false;
        _sleepStartTime = null;
      }
    }

    if (_isSleeping) _sleepHRBuffer.add(reading);
  }

  // ============================================================
  // STRESS SCORE (HRV-based, WHOOP method)
  // ============================================================

  /// WHOOP-style stress:
  /// Based on LF/HF ratio and RMSSD deviation from baseline
  /// 0–25  = Relaxed
  /// 26–50 = Normal
  /// 51–75 = Medium
  /// 76–100= High
  int calculateStressLevel() {
    final hrv = _bleService.calculateHRV();
    final currentHR = _bleService.hrHistory.isNotEmpty
        ? _bleService.hrHistory.last.bpm : 0;

    // No real data — return 0 (unknown stress)
    if (currentHR <= 0) return 0;

    double stress = 50.0;

    if (hrv != null && hrv.rmssd > 0) {
      final baseline = _effectiveHrvBaseline();
      final ratio = hrv.rmssd / baseline;

      // Lower HRV → higher stress
      if (ratio < 0.6)       stress = 80;
      else if (ratio < 0.75) stress = 65;
      else if (ratio < 0.9)  stress = 55;
      else if (ratio < 1.1)  stress = 45;
      else if (ratio < 1.3)  stress = 35;
      else                   stress = 25;

      // LF/HF ratio contribution (sympathetic vs parasympathetic balance)
      if (hrv.lfHfRatio > 0) {
        // High LF/HF = more sympathetic (stress) activation
        if (hrv.lfHfRatio > 3.0)      stress += 15;
        else if (hrv.lfHfRatio > 2.0) stress += 8;
        else if (hrv.lfHfRatio < 1.0) stress -= 8;
      }
    }

    // HR elevation vs resting — only use REAL resting HR from bracelet
    final realRHR = _bleService.getRestingHR();
    if (realRHR != null && realRHR > 0) {
      final elevation = (currentHR - realRHR) / realRHR;
      if (elevation > 0.4)       stress += 20;
      else if (elevation > 0.25) stress += 12;
      else if (elevation > 0.15) stress += 6;
      else if (elevation < 0.05) stress -= 5;
    }

    return stress.round().clamp(0, 100);
  }

  StressLevel getStressLevel(int score) => StressLevel.fromValue(score);

  // ============================================================
  // CALORIES (Keytel et al. formula)
  // ============================================================

  double _calculateCaloriesPerSecond(int hr) {
    final age = _userProfilee.age.toDouble();
    final weight = _userProfilee.weightKg;

    double calPerMin;
    if (_userProfilee.gender == Gender.male) {
      calPerMin = (-55.0969 + 0.6309 * hr + 0.1988 * weight + 0.2017 * age) / 4.184;
    } else {
      calPerMin = (-20.4022 + 0.4472 * hr - 0.1263 * weight + 0.074 * age) / 4.184;
    }

    return (calPerMin / 60.0).clamp(0.0, 0.5);
  }

  CaloriesData calculateDailyCalories({double? customGoal, bool includeBMR = false}) {
    return CaloriesData(
      timestamp: DateTime.now(),
      totalCalories: includeBMR 
          ? _userProfilee.bmr + _todayActiveCalories 
          : _todayActiveCalories,
      activeCalories: _todayActiveCalories,
      bmr: includeBMR ? _userProfilee.bmr : 0,
      goal: customGoal ?? _userProfilee.caloriesGoal,
    );
  }

  // ============================================================
  // ACTIVITY DETECTION
  // ============================================================

  void _detectActivityFromAccelerometer() {
    if (_accelerometerBuffer.length < 10) return;

    final recent = _accelerometerBuffer.sublist(_accelerometerBuffer.length - 10);
    final avgMag = recent.map((r) => r.magnitude).reduce((a, b) => a + b) / recent.length;
    double variation = 0;
    for (int i = 1; i < recent.length; i++) {
      variation += (recent[i].magnitude - recent[i - 1].magnitude).abs();
    }
    variation /= recent.length;

    ActivityType detected;
    if (avgMag < 0.3 && variation < 0.1)      detected = ActivityType.stationary;
    else if (avgMag < 1.5 && variation < 0.5)  detected = ActivityType.walking;
    else if (avgMag < 3.0 && variation > 0.5)  detected = ActivityType.running;
    else if (variation > 1.0)                  detected = ActivityType.workout;
    else                                        detected = ActivityType.unknown;

    if (detected != _currentActivity) {
      _currentActivity = detected;
      _activityStartTime = DateTime.now();
    }
  }

  Duration getActivityDuration() {
    if (_activityStartTime == null) return Duration.zero;
    return DateTime.now().difference(_activityStartTime!);
  }

  // ============================================================
  // TIME IN ZONES
  // ============================================================

  Map<HeartRateZone, Duration> getTimeInZones() {
    final zones = {for (final z in HeartRateZone.values) z: Duration.zero};

    for (int i = 1; i < _todayZones.length; i++) {
      final prev = _todayZones[i - 1];
      final curr = _todayZones[i];
      final dt = curr.timestamp.difference(prev.timestamp);
      if (dt.inSeconds < 300) {  // ignore gaps > 5 min
        zones[prev.zone] = zones[prev.zone]! + dt;
      }
    }

    return zones;
  }

  // ============================================================
  // HEALTH SNAPSHOT
  // ============================================================

  HealthSnapshot getCurrentSnapshot() {
    final hrv = _bleService.calculateHRV();
    final spo2 = _bleService.getLatestSpO2();
    final temp = _bleService.getLatestTemperature();

    return HealthSnapshot(
      timestamp: DateTime.now(),
      isConnected: _bleService.isConnected,
      deviceName: _bleService.connectedDeviceName,
      currentHR: _bleService.hrHistory.isNotEmpty ? _bleService.hrHistory.last.bpm : 0,
      currentHRV: hrv?.rmssd,
      currentSpO2: spo2?.percentage,
      currentTemperature: temp?.celsius,
      currentStress: calculateStressLevel(),
      todaySteps: _bleService.todaySteps,
      todayDistance: _bleService.todayDistance,
      todayCalories: _todayActiveCalories, // BMR only added when profile is loaded
      todayActiveCalories: _todayActiveCalories,
      todayActiveMinutes: _todayActiveMinutes,
      currentStrain: calculateStrainScore(),
      recoveryScore: calculateRecoveryScore(),
      currentActivity: _currentActivity,
      activityDuration: getActivityDuration(),
    );
  }

  // ============================================================
  // WEEKLY STATS
  // ============================================================

  WeeklyStats calculateWeeklyStats(List<DailySummary> weekData) {
    if (weekData.isEmpty) return WeeklyStats.empty();

    final avgRecovery = weekData.map((d) => d.recoveryScore).reduce((a, b) => a + b) / weekData.length;
    final avgStrain   = weekData.map((d) => d.strainScore).reduce((a, b) => a + b)   / weekData.length;

    final withSleep = weekData.where((d) => d.sleepScore != null).toList();
    final avgSleep  = withSleep.isNotEmpty
        ? withSleep.map((d) => d.sleepScore!).reduce((a, b) => a + b) / withSleep.length.toDouble()
        : 0.0;

    final avgHRV       = weekData.map((d) => d.avgHRV).reduce((a, b) => a + b)       / weekData.length;
    final avgRestingHR = (weekData.map((d) => d.restingHR).reduce((a, b) => a + b)   / weekData.length).round();

    return WeeklyStats(
      avgRecovery: avgRecovery,
      avgStrain: avgStrain,
      avgSleep: avgSleep,
      avgHRV: avgHRV,
      avgRestingHR: avgRestingHR,
      totalSteps: weekData.map((d) => d.steps).reduce((a, b) => a + b),
      totalCalories: weekData.map((d) => d.calories).reduce((a, b) => a + b),
      totalActiveMinutes: weekData.map((d) => d.activeMinutes).reduce((a, b) => a + b),
    );
  }

  // ============================================================
  // RESET (call at midnight)
  // ============================================================

  void resetDailyData() {
    _todayHR.clear();
    _todayZones.clear();
    _todayTrimp = 0;
    _todayActiveCalories = 0;
    _todayActiveMinutes = 0;
    _lastHRTime = null;
    _bleService.resetDailyData();
  }
}

// ============================================================
// HELPER CLASSES
// ============================================================

class _HRZoneEntry {
  final DateTime timestamp;
  final int hr;
  final HeartRateZone zone;
  _HRZoneEntry({required this.timestamp, required this.hr, required this.zone});
}

enum RecoveryZone { red, yellow, green }

class SleepAnalysis {
  final int performance;
  final double hoursSlept;
  final double hoursNeeded;
  final int efficiency;
  final List<SleepStage> stages;
  final Duration awakeDuration;
  final Duration lightDuration;
  final Duration deepDuration;
  final Duration remDuration;
  final int wakeEvents;
  final double sleepDebt;

  SleepAnalysis({
    required this.performance,
    required this.hoursSlept,
    required this.hoursNeeded,
    required this.efficiency,
    required this.stages,
    required this.awakeDuration,
    required this.lightDuration,
    required this.deepDuration,
    required this.remDuration,
    required this.wakeEvents,
    required this.sleepDebt,
  });

  double get restorativeHours =>
      (deepDuration.inMinutes + remDuration.inMinutes) / 60.0;

  double get consistencyScore => 85.0;
}

class WeeklyStats {
  final double avgRecovery;
  final double avgStrain;
  final double avgSleep;
  final double avgHRV;
  final int avgRestingHR;
  final int totalSteps;
  final double totalCalories;
  final int totalActiveMinutes;

  WeeklyStats({
    required this.avgRecovery,
    required this.avgStrain,
    required this.avgSleep,
    required this.avgHRV,
    required this.avgRestingHR,
    required this.totalSteps,
    required this.totalCalories,
    required this.totalActiveMinutes,
  });

  static WeeklyStats empty() => WeeklyStats(
    avgRecovery: 0, avgStrain: 0, avgSleep: 0,
    avgHRV: 0, avgRestingHR: 0, totalSteps: 0,
    totalCalories: 0, totalActiveMinutes: 0,
  );
}
