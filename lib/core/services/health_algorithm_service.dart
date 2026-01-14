import 'dart:math' as math;
import '../models/health_data.dart';
import 'ble_health_service.dart';

/// Comprehensive Health Algorithm Service
/// Calculates all derived metrics: Recovery, Strain, Sleep, Stress, Calories, Activity Detection
class HealthAlgorithmService {
  static final HealthAlgorithmService _instance = HealthAlgorithmService._internal();
  factory HealthAlgorithmService() => _instance;
  HealthAlgorithmService._internal();

  final BleHealthService _bleService = BleHealthService();

  // User profile
  UserHealthProfile _userProfile = UserHealthProfile.defaultProfile();

  // Today's accumulated data
  final List<HeartRateReading> _todayHR = [];
  final List<_HRZoneEntry> _todayZones = [];
  final List<AccelerometerReading> _accelerometerBuffer = [];
  double _todayStrain = 0;
  double _todayActiveCalories = 0;
  int _todayActiveMinutes = 0;
  ActivityType _currentActivity = ActivityType.stationary;
  DateTime? _activityStartTime;
  
  // Sleep tracking
  bool _isSleeping = false;
  DateTime? _sleepStartTime;
  final List<HeartRateReading> _sleepHRBuffer = [];
  SleepSession? _lastCompletedSleep;
  
  // Callback for when sleep session completes
  Function(DateTime bedTime, DateTime wakeTime)? onSleepSessionComplete;

  // Getters
  UserHealthProfile get userProfile => _userProfile;
  ActivityType get currentActivity => _currentActivity;
  bool get isSleeping => _isSleeping;
  double get todayActiveCalories => _todayActiveCalories;
  int get todayActiveMinutes => _todayActiveMinutes;
  SleepSession? get lastCompletedSleep => _lastCompletedSleep;

  /// Initialize service and start listening to data
  void initialize() {
    _bleService.heartRateStream.listen(_processHeartRateReading);
    _bleService.accelerometerStream.listen(_processAccelerometerReading);
    _bleService.activityStream.listen(_processActivityReading);
  }

  /// Set user profile
  void setUserProfile(UserHealthProfile profile) {
    _userProfile = profile;
  }

  /// Update user profile with individual fields
  void updateProfile({
    int? age,
    double? heightCm,
    double? weightKg,
    Gender? gender,
    int? restingHR,
    double? baselineHRV,
    double? sleepNeedHours,
    int? stepsGoal,
    double? caloriesGoal,
  }) {
    _userProfile = UserHealthProfile(
      age: age ?? _userProfile.age,
      heightCm: heightCm ?? _userProfile.heightCm,
      weightKg: weightKg ?? _userProfile.weightKg,
      gender: gender ?? _userProfile.gender,
      restingHR: restingHR ?? _userProfile.restingHR,
      baselineHRV: baselineHRV ?? _userProfile.baselineHRV,
      sleepNeedHours: sleepNeedHours ?? _userProfile.sleepNeedHours,
      stepsGoal: stepsGoal ?? _userProfile.stepsGoal,
      caloriesGoal: caloriesGoal ?? _userProfile.caloriesGoal,
    );
  }

  void _processHeartRateReading(HeartRateReading reading) {
    _todayHR.add(reading);
    
    // Calculate zone and strain contribution
    HeartRateZone zone = HeartRateZone.fromBPM(reading.bpm, _userProfile.maxHR);
    double strainContribution = _calculateStrainContribution(zone);
    _todayStrain += strainContribution;
    
    // Track time in zones
    _todayZones.add(_HRZoneEntry(
      timestamp: reading.timestamp,
      hr: reading.bpm,
      zone: zone,
    ));
    
    // Calculate calories burned
    double caloriesPerSecond = _calculateCaloriesPerSecond(reading.bpm);
    _todayActiveCalories += caloriesPerSecond;
    
    // Track active minutes (HR > 50% max)
    if (reading.bpm > _userProfile.maxHR * 0.5) {
      _todayActiveMinutes++;
    }
    
    // Sleep detection from HR patterns
    _detectSleepFromHR(reading);
  }

  void _processAccelerometerReading(AccelerometerReading reading) {
    _accelerometerBuffer.add(reading);
    if (_accelerometerBuffer.length > 100) {
      _accelerometerBuffer.removeAt(0);
    }
    
    // Detect activity from accelerometer
    _detectActivityFromAccelerometer();
  }

  void _processActivityReading(ActivityReading reading) {
    _currentActivity = reading.type;
    _activityStartTime = reading.timestamp;
  }

  // ============== RECOVERY SCORE ==============
  
  /// Calculate Recovery Score (0-100)
  /// Based on: HRV, Resting HR, Sleep Quality, Previous Day Strain
  int calculateRecoveryScore({
    SleepSession? lastNightSleep,
    double? previousDayStrain,
  }) {
    double score = 50; // Base score
    
    // HRV component (35% of score)
    HRVReading? hrv = _bleService.calculateHRV();
    if (hrv != null) {
      double hrvRatio = hrv.rmssd / _userProfile.baselineHRV;
      double hrvScore = 50 + (hrvRatio - 1) * 50;
      hrvScore = hrvScore.clamp(0, 100);
      score = score * 0.65 + hrvScore * 0.35;
    }
    
    // Resting HR component (25% of score)
    // Use BLE service resting HR if available, otherwise fallback to user profile
    int restingHR = _bleService.getRestingHR() ?? _userProfile.restingHR;
    double hrRatio = _userProfile.restingHR / restingHR;
    double hrScore = 50 + (hrRatio - 1) * 100;
    hrScore = hrScore.clamp(0, 100);
    score = score * 0.75 + hrScore * 0.25;
    
    // Sleep component (25% of score)
    if (lastNightSleep != null) {
      double sleepScore = lastNightSleep.sleepScore.toDouble();
      score = score * 0.75 + sleepScore * 0.25;
    }
    
    // Previous day strain penalty (15% impact)
    if (previousDayStrain != null && previousDayStrain > 15) {
      double strainPenalty = (previousDayStrain - 15) * 3;
      score -= strainPenalty;
    }
    
    return score.round().clamp(0, 100);
  }

  /// Get recovery zone from score
  RecoveryZone getRecoveryZone(int score) {
    if (score >= 67) return RecoveryZone.green;
    if (score >= 34) return RecoveryZone.yellow;
    return RecoveryZone.red;
  }

  // ============== STRAIN SCORE ==============
  
  /// Calculate Strain Score (0.0 - 21.0)
  double calculateStrainScore() {
    return (_todayStrain / 100).clamp(0.0, 21.0);
  }

  double _calculateStrainContribution(HeartRateZone zone) {
    // Exponential strain based on zone
    switch (zone) {
      case HeartRateZone.rest:
        return 0.0;
      case HeartRateZone.warmup:
        return 0.02;
      case HeartRateZone.fatBurn:
        return 0.08;
      case HeartRateZone.cardio:
        return 0.25;
      case HeartRateZone.peak:
        return 0.70;
      case HeartRateZone.maxEffort:
        return 1.50;
    }
  }

  /// Calculate strain for a specific activity
  double calculateActivityStrain({
    required Duration duration,
    required int avgHeartRate,
    required ActivityType activityType,
  }) {
    double zonePercent = avgHeartRate / _userProfile.maxHR;
    double baseStrain = 0;
    
    if (zonePercent < 0.5) baseStrain = 0.5;
    else if (zonePercent < 0.6) baseStrain = 2.0;
    else if (zonePercent < 0.7) baseStrain = 5.0;
    else if (zonePercent < 0.8) baseStrain = 9.0;
    else if (zonePercent < 0.9) baseStrain = 14.0;
    else baseStrain = 18.0;
    
    // Adjust for duration
    double durationFactor = duration.inMinutes / 60.0;
    
    // Activity type multiplier
    double activityMultiplier = _getActivityMultiplier(activityType);
    
    return (baseStrain * durationFactor * activityMultiplier).clamp(0.0, 21.0);
  }

  double _getActivityMultiplier(ActivityType type) {
    switch (type) {
      case ActivityType.running:
        return 1.2;
      case ActivityType.cycling:
        return 1.1;
      case ActivityType.swimming:
        return 1.3;
      case ActivityType.workout:
        return 1.0;
      case ActivityType.yoga:
        return 0.6;
      case ActivityType.walking:
        return 0.7;
      default:
        return 1.0;
    }
  }

  // ============== SLEEP ANALYSIS ==============
  
  /// Comprehensive sleep analysis
  SleepAnalysis analyzeSleep({
    required DateTime bedTime,
    required DateTime wakeTime,
    List<HeartRateReading>? sleepHR,
  }) {
    sleepHR ??= _getSleepHR(bedTime, wakeTime);
    
    Duration totalTime = wakeTime.difference(bedTime);
    
    // Analyze sleep stages
    List<SleepStage> stages = _detectSleepStages(sleepHR, bedTime);
    
    // Calculate durations
    Duration awakeDuration = Duration.zero;
    Duration lightDuration = Duration.zero;
    Duration deepDuration = Duration.zero;
    Duration remDuration = Duration.zero;
    
    for (var stage in stages) {
      switch (stage.type) {
        case SleepStageType.awake:
          awakeDuration += stage.duration;
          break;
        case SleepStageType.light:
          lightDuration += stage.duration;
          break;
        case SleepStageType.deep:
          deepDuration += stage.duration;
          break;
        case SleepStageType.rem:
          remDuration += stage.duration;
          break;
      }
    }
    
    Duration actualSleep = totalTime - awakeDuration;
    double hoursSlept = actualSleep.inMinutes / 60.0;
    
    // Calculate efficiency
    int efficiency = totalTime.inMinutes > 0 
        ? ((actualSleep.inMinutes / totalTime.inMinutes) * 100).round() 
        : 0;
    
    // Calculate sleep debt
    double sleepDebt = (_userProfile.sleepNeedHours - hoursSlept).clamp(0, 24);
    
    // Calculate performance score
    double performance = _calculateSleepPerformance(
      hoursSlept: hoursSlept,
      hoursNeeded: _userProfile.sleepNeedHours,
      efficiency: efficiency,
      deepDuration: deepDuration,
      remDuration: remDuration,
      actualSleep: actualSleep,
      wakeEvents: _countWakeEvents(stages),
    );
    
    return SleepAnalysis(
      performance: performance.round().clamp(0, 100),
      hoursSlept: hoursSlept,
      hoursNeeded: _userProfile.sleepNeedHours,
      efficiency: efficiency,
      stages: stages,
      awakeDuration: awakeDuration,
      lightDuration: lightDuration,
      deepDuration: deepDuration,
      remDuration: remDuration,
      wakeEvents: _countWakeEvents(stages),
      sleepDebt: sleepDebt,
    );
  }

  double _calculateSleepPerformance({
    required double hoursSlept,
    required double hoursNeeded,
    required int efficiency,
    required Duration deepDuration,
    required Duration remDuration,
    required Duration actualSleep,
    required int wakeEvents,
  }) {
    // Hours vs need (40%)
    double hoursScore = (hoursSlept / hoursNeeded).clamp(0, 1.2) * 100;
    
    // Efficiency (25%)
    double efficiencyScore = efficiency.toDouble();
    
    // Restorative sleep ratio (25%)
    double restorativeMinutes = (deepDuration.inMinutes + remDuration.inMinutes).toDouble();
    double totalMinutes = actualSleep.inMinutes.toDouble();
    double restorativeRatio = totalMinutes > 0 ? (restorativeMinutes / totalMinutes) : 0;
    double restorativeScore = restorativeRatio * 200; // Target: ~50% restorative
    
    // Wake events penalty (10%)
    double wakeScore = math.max(0, 100 - wakeEvents * 10).toDouble();
    
    return hoursScore * 0.40 + efficiencyScore * 0.25 + 
           restorativeScore * 0.25 + wakeScore * 0.10;
  }

  List<HeartRateReading> _getSleepHR(DateTime bedTime, DateTime wakeTime) {
    // Get HR readings from sleep period
    var sleepHR = _todayHR.where((r) => 
      r.timestamp.isAfter(bedTime) && r.timestamp.isBefore(wakeTime)
    ).toList();
    
    // Return only real HR data - no mock data
    return sleepHR;
  }

  List<SleepStage> _detectSleepStages(List<HeartRateReading> hrReadings, DateTime startTime) {
    List<SleepStage> stages = [];
    if (hrReadings.isEmpty) return stages;
    
    // Calculate baseline HR for this session
    int avgHR = (hrReadings.map((r) => r.bpm).reduce((a, b) => a + b) / hrReadings.length).round();
    int minHR = hrReadings.map((r) => r.bpm).reduce((a, b) => a < b ? a : b);
    int maxHR = hrReadings.map((r) => r.bpm).reduce((a, b) => a > b ? a : b);
    
    // Calculate HRV for each segment if available
    
    SleepStageType currentStage = SleepStageType.light;
    DateTime stageStart = startTime;
    
    // Use 5-minute windows for stage detection
    int windowSize = 5;
    for (int i = 0; i < hrReadings.length; i += windowSize) {
      int endIdx = math.min(i + windowSize, hrReadings.length);
      var window = hrReadings.sublist(i, endIdx);
      
      double windowAvgHR = window.map((r) => r.bpm).reduce((a, b) => a + b) / window.length;
      double hrRatio = windowAvgHR / avgHR;
      
      // Calculate HR variability in window
      double hrVariability = 0;
      if (window.length > 1) {
        for (int j = 1; j < window.length; j++) {
          hrVariability += (window[j].bpm - window[j-1].bpm).abs();
        }
        hrVariability /= (window.length - 1);
      }
      
      // Detect stage based on HR patterns
      SleepStageType detectedStage;
      
      if (windowAvgHR > avgHR + 10 || hrVariability > 8) {
        // High HR or high variability = awake
        detectedStage = SleepStageType.awake;
      } else if (hrRatio < 0.92 && hrVariability < 3) {
        // Very low HR, low variability = deep sleep
        detectedStage = SleepStageType.deep;
      } else if (hrRatio > 0.98 && hrRatio < 1.08 && hrVariability > 4) {
        // Elevated HR with variability = REM
        detectedStage = SleepStageType.rem;
      } else {
        // Everything else = light sleep
        detectedStage = SleepStageType.light;
      }
      
      // Add stage change
      if (detectedStage != currentStage || i + windowSize >= hrReadings.length) {
        stages.add(SleepStage(
          startTime: stageStart,
          endTime: window.last.timestamp,
          type: currentStage,
        ));
        currentStage = detectedStage;
        stageStart = window.last.timestamp;
      }
    }
    
    return stages;
  }

  int _countWakeEvents(List<SleepStage> stages) {
    return stages.where((s) => s.type == SleepStageType.awake).length;
  }

  void _detectSleepFromHR(HeartRateReading reading) {
    // Simple sleep detection based on sustained low HR
    int restingThreshold = (_userProfile.restingHR * 1.1).round();
    
    if (!_isSleeping && reading.bpm < restingThreshold) {
      // Check if HR has been low for 20+ minutes
      int lowHRCount = _todayHR.reversed.take(20).where((r) => r.bpm < restingThreshold).length;
      if (lowHRCount >= 15) {
        _isSleeping = true;
        _sleepStartTime = _todayHR[_todayHR.length - 20].timestamp;
        _sleepHRBuffer.clear();
      }
    } else if (_isSleeping && reading.bpm > restingThreshold + 20) {
      // Check for wake up (sustained elevated HR)
      int highHRCount = _todayHR.reversed.take(10).where((r) => r.bpm > restingThreshold + 15).length;
      if (highHRCount >= 7) {
        // Wake up detected - trigger sleep analysis
        DateTime wakeTime = DateTime.now();
        if (_sleepStartTime != null) {
          // Notify callback to analyze sleep
          if (onSleepSessionComplete != null) {
            onSleepSessionComplete!(_sleepStartTime!, wakeTime);
          }
        }
        _isSleeping = false;
        _sleepStartTime = null;
      }
    }
    
    if (_isSleeping) {
      _sleepHRBuffer.add(reading);
    }
  }


  // ============== STRESS CALCULATION ==============
  
  /// Calculate stress level (0-100)
  int calculateStressLevel() {
    HRVReading? hrv = _bleService.calculateHRV();
    int currentHR = _bleService.hrHistory.isNotEmpty ? _bleService.hrHistory.last.bpm : 0;
    
    double stressScore = 50; // baseline
    
    // HRV-based stress (lower HRV = higher stress)
    if (hrv != null) {
      double hrvRatio = hrv.rmssd / _userProfile.baselineHRV;
      if (hrvRatio < 0.7) {
        stressScore += 30; // High stress
      } else if (hrvRatio < 0.9) {
        stressScore += 15; // Medium stress
      } else if (hrvRatio > 1.1) {
        stressScore -= 15; // Low stress
      }
      
      // pNN50 factor (lower = more stress)
      if (hrv.pnn50 < 10) stressScore += 10;
      else if (hrv.pnn50 > 30) stressScore -= 10;
    }
    
    // Current HR vs resting (elevated HR = stress)
    // Use BLE service resting HR if available, otherwise fallback to user profile
    int restingHR = _bleService.getRestingHR() ?? _userProfile.restingHR;
    if (currentHR > 0) {
      double hrElevation = (currentHR - restingHR) / restingHR;
      if (hrElevation > 0.3) {
        stressScore += 20;
      } else if (hrElevation > 0.15) {
        stressScore += 10;
      }
    }
    
    return stressScore.round().clamp(0, 100);
  }

  StressLevel getStressLevel(int score) {
    return StressLevel.fromValue(score);
  }

  // ============== CALORIES CALCULATION ==============
  
  /// Calculate calories burned per second based on HR
  double _calculateCaloriesPerSecond(int hr) {
    // Using modified Keytel et al. formula
    double age = _userProfile.age.toDouble();
    double weight = _userProfile.weightKg;
    
    double calories;
    if (_userProfile.gender == Gender.male) {
      calories = (-55.0969 + 0.6309 * hr + 0.1988 * weight + 0.2017 * age) / 4.184;
    } else {
      calories = (-20.4022 + 0.4472 * hr - 0.1263 * weight + 0.074 * age) / 4.184;
    }
    
    // Convert from cal/min to cal/sec
    return (calories / 60).clamp(0, 0.5);
  }

  /// Calculate total daily calories
  /// Can use plan service for dynamic calorie goals
  CaloriesData calculateDailyCalories({double? customGoal}) {
    final goal = customGoal ?? _userProfile.caloriesGoal;
    return CaloriesData(
      timestamp: DateTime.now(),
      totalCalories: _userProfile.bmr + _todayActiveCalories,
      activeCalories: _todayActiveCalories,
      bmr: _userProfile.bmr,
      goal: goal,
    );
  }

  // ============== ACTIVITY DETECTION ==============
  
  void _detectActivityFromAccelerometer() {
    if (_accelerometerBuffer.length < 10) return;
    
    var recent = _accelerometerBuffer.sublist(_accelerometerBuffer.length - 10);
    
    // Calculate average magnitude and variation
    double avgMagnitude = recent.map((r) => r.magnitude).reduce((a, b) => a + b) / recent.length;
    double variation = 0;
    for (int i = 1; i < recent.length; i++) {
      variation += (recent[i].magnitude - recent[i-1].magnitude).abs();
    }
    variation /= recent.length;
    
    // Detect activity type
    ActivityType detected;
    if (avgMagnitude < 0.3 && variation < 0.1) {
      detected = ActivityType.stationary;
    } else if (avgMagnitude < 1.5 && variation < 0.5) {
      detected = ActivityType.walking;
    } else if (avgMagnitude < 3.0 && variation > 0.5) {
      detected = ActivityType.running;
    } else if (variation > 1.0) {
      detected = ActivityType.workout;
    } else {
      detected = ActivityType.unknown;
    }
    
    // Only update if confident
    if (detected != _currentActivity) {
      _currentActivity = detected;
      _activityStartTime = DateTime.now();
    }
  }

  /// Get current activity duration
  Duration getActivityDuration() {
    if (_activityStartTime == null) return Duration.zero;
    return DateTime.now().difference(_activityStartTime!);
  }

  // ============== TIME IN ZONES ==============
  
  /// Get time spent in each HR zone today
  Map<HeartRateZone, Duration> getTimeInZones() {
    Map<HeartRateZone, Duration> zones = {
      for (var zone in HeartRateZone.values) zone: Duration.zero
    };
    
    for (int i = 1; i < _todayZones.length; i++) {
      var prev = _todayZones[i - 1];
      var curr = _todayZones[i];
      var duration = curr.timestamp.difference(prev.timestamp);
      zones[prev.zone] = zones[prev.zone]! + duration;
    }
    
    return zones;
  }

  // ============== HEALTH SNAPSHOT ==============
  
  /// Get comprehensive current health snapshot
  HealthSnapshot getCurrentSnapshot() {
    var hrv = _bleService.calculateHRV();
    var spo2 = _bleService.getLatestSpO2();
    var temp = _bleService.getLatestTemperature();
    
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
      todayCalories: _userProfile.bmr + _todayActiveCalories,
      todayActiveCalories: _todayActiveCalories,
      todayActiveMinutes: _todayActiveMinutes,
      currentStrain: calculateStrainScore(),
      recoveryScore: calculateRecoveryScore(),
      currentActivity: _currentActivity,
      activityDuration: getActivityDuration(),
    );
  }

  // ============== WEEKLY STATS ==============
  
  /// Calculate weekly averages
  WeeklyStats calculateWeeklyStats(List<DailySummary> weekData) {
    if (weekData.isEmpty) return WeeklyStats.empty();
    
    double avgRecovery = weekData.map((d) => d.recoveryScore).reduce((a, b) => a + b) / weekData.length;
    double avgStrain = weekData.map((d) => d.strainScore).reduce((a, b) => a + b) / weekData.length;
    
    var withSleep = weekData.where((d) => d.sleepScore != null).toList();
    double avgSleep = withSleep.isNotEmpty 
        ? withSleep.map((d) => d.sleepScore!).reduce((a, b) => a + b) / withSleep.length 
        : 0;
    
    double avgHRV = weekData.map((d) => d.avgHRV).reduce((a, b) => a + b) / weekData.length;
    int avgRestingHR = (weekData.map((d) => d.restingHR).reduce((a, b) => a + b) / weekData.length).round();
    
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

  // ============== RESET ==============
  
  /// Reset daily data (call at midnight)
  void resetDailyData() {
    _todayHR.clear();
    _todayZones.clear();
    _todayStrain = 0;
    _todayActiveCalories = 0;
    _todayActiveMinutes = 0;
    _bleService.resetDailyData();
  }
}

// ============== HELPER CLASSES ==============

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

  double get restorativeHours => (deepDuration.inMinutes + remDuration.inMinutes) / 60.0;
  
  double get consistencyScore {
    // Based on bedtime/wake time consistency
    return 85.0; // Would need historical data
  }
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
    avgRecovery: 0,
    avgStrain: 0,
    avgSleep: 0,
    avgHRV: 0,
    avgRestingHR: 0,
    totalSteps: 0,
    totalCalories: 0,
    totalActiveMinutes: 0,
  );
}
