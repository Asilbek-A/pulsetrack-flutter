/// Comprehensive Health Data Models for all sensor readings and calculations

import 'dart:math' as math;

// ============== HEART RATE ==============
class HeartRateReading {
  final DateTime timestamp;
  final int bpm;
  final int? rrInterval; // R-R interval in ms (for HRV calculation)
  final HeartRateZone zone;

  HeartRateReading({
    required this.timestamp,
    required this.bpm,
    this.rrInterval,
    HeartRateZone? zone,
  }) : zone = zone ?? HeartRateZone.fromBPM(bpm, 190);

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'bpm': bpm,
    'rrInterval': rrInterval,
    'zone': zone.index,
  };

  factory HeartRateReading.fromJson(Map<String, dynamic> json) => HeartRateReading(
    timestamp: DateTime.parse(json['timestamp']),
    bpm: json['bpm'],
    rrInterval: json['rrInterval'],
  );
}

enum HeartRateZone {
  rest,      // < 50% max HR
  warmup,    // 50-60% max HR
  fatBurn,   // 60-70% max HR
  cardio,    // 70-80% max HR
  peak,      // 80-90% max HR
  maxEffort; // > 90% max HR

  static HeartRateZone fromBPM(int bpm, int maxHR) {
    double percent = bpm / maxHR;
    if (percent < 0.5) return HeartRateZone.rest;
    if (percent < 0.6) return HeartRateZone.warmup;
    if (percent < 0.7) return HeartRateZone.fatBurn;
    if (percent < 0.8) return HeartRateZone.cardio;
    if (percent < 0.9) return HeartRateZone.peak;
    return HeartRateZone.maxEffort;
  }

  String get displayName {
    switch (this) {
      case HeartRateZone.rest: return 'Rest';
      case HeartRateZone.warmup: return 'Warm Up';
      case HeartRateZone.fatBurn: return 'Fat Burn';
      case HeartRateZone.cardio: return 'Cardio';
      case HeartRateZone.peak: return 'Peak';
      case HeartRateZone.maxEffort: return 'Max Effort';
    }
  }
}

// ============== HRV (Heart Rate Variability) ==============
class HRVReading {
  final DateTime timestamp;
  final double rmssd;    // Root Mean Square of Successive Differences
  final double sdnn;     // Standard Deviation of NN intervals
  final double pnn50;    // Percentage of successive RR intervals > 50ms
  final double lf;       // Low Frequency power (0.04-0.15 Hz)
  final double hf;       // High Frequency power (0.15-0.4 Hz)
  final double lfHfRatio;// LF/HF ratio (stress indicator)
  final int sampleCount;

  HRVReading({
    required this.timestamp,
    required this.rmssd,
    required this.sdnn,
    required this.pnn50,
    this.lf = 0,
    this.hf = 0,
    this.lfHfRatio = 0,
    required this.sampleCount,
  });

  /// HRV quality assessment
  HRVQuality get quality {
    if (rmssd >= 50) return HRVQuality.excellent;
    if (rmssd >= 35) return HRVQuality.good;
    if (rmssd >= 20) return HRVQuality.fair;
    return HRVQuality.poor;
  }

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'rmssd': rmssd,
    'sdnn': sdnn,
    'pnn50': pnn50,
    'lf': lf,
    'hf': hf,
    'lfHfRatio': lfHfRatio,
    'sampleCount': sampleCount,
  };
}

enum HRVQuality { poor, fair, good, excellent }

// ============== SpO2 (Blood Oxygen) ==============
class SpO2Reading {
  final DateTime timestamp;
  final int percentage;  // 0-100%
  final int? perfusionIndex; // Blood flow quality
  final SpO2Status status;

  SpO2Reading({
    required this.timestamp,
    required this.percentage,
    this.perfusionIndex,
  }) : status = SpO2Status.fromPercentage(percentage);

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'percentage': percentage,
    'perfusionIndex': perfusionIndex,
    'status': status.index,
  };
}

enum SpO2Status {
  critical,  // < 90%
  low,       // 90-94%
  normal,    // 95-100%
  unknown;

  static SpO2Status fromPercentage(int percentage) {
    if (percentage < 90) return SpO2Status.critical;
    if (percentage < 95) return SpO2Status.low;
    if (percentage <= 100) return SpO2Status.normal;
    return SpO2Status.unknown;
  }
}

// ============== TEMPERATURE ==============
class TemperatureReading {
  final DateTime timestamp;
  final double celsius;
  final TemperatureLocation location;
  final TemperatureStatus status;

  TemperatureReading({
    required this.timestamp,
    required this.celsius,
    this.location = TemperatureLocation.wrist,
  }) : status = TemperatureStatus.fromCelsius(celsius, location);

  double get fahrenheit => celsius * 9 / 5 + 32;

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'celsius': celsius,
    'location': location.index,
    'status': status.index,
  };
}

enum TemperatureLocation { wrist, forehead, ear, oral }

enum TemperatureStatus {
  low,       // < 35°C (wrist: < 32°C)
  normal,    // 35-37.5°C (wrist: 32-35°C)
  elevated,  // 37.5-38.5°C (wrist: 35-36°C)
  fever,     // > 38.5°C (wrist: > 36°C)
  unknown;

  static TemperatureStatus fromCelsius(double celsius, TemperatureLocation location) {
    // Wrist temperature is typically 3-4°C lower than core body temp
    if (location == TemperatureLocation.wrist) {
      if (celsius < 31) return TemperatureStatus.low;
      if (celsius < 35) return TemperatureStatus.normal;
      if (celsius < 36.5) return TemperatureStatus.elevated;
      return TemperatureStatus.fever;
    } else {
      // Core body temperature
      if (celsius < 35) return TemperatureStatus.low;
      if (celsius < 37.5) return TemperatureStatus.normal;
      if (celsius < 38.5) return TemperatureStatus.elevated;
      return TemperatureStatus.fever;
    }
  }
}

// ============== STEPS & ACTIVITY ==============
class StepsReading {
  final DateTime timestamp;
  final int steps;
  final int goal;
  final double distance; // in meters
  final int floors;
  final Duration activeTime;

  StepsReading({
    required this.timestamp,
    required this.steps,
    this.goal = 10000,
    this.distance = 0,
    this.floors = 0,
    this.activeTime = Duration.zero,
  });

  double get progressPercent => (steps / goal).clamp(0.0, 1.0);
  double get distanceKm => distance / 1000;
  double get distanceMiles => distance / 1609.34;

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'steps': steps,
    'goal': goal,
    'distance': distance,
    'floors': floors,
    'activeTime': activeTime.inSeconds,
  };
}

// ============== ACCELEROMETER ==============
class AccelerometerReading {
  final DateTime timestamp;
  final double x;
  final double y;
  final double z;

  AccelerometerReading({
    required this.timestamp,
    required this.x,
    required this.y,
    required this.z,
  });

  double get magnitude => math.sqrt(x * x + y * y + z * z);
  
  bool get isMoving => magnitude > 1.2; // threshold for movement detection
  bool get isStationary => magnitude < 0.3;
  
  ActivityIntensity get intensity {
    if (magnitude < 0.5) return ActivityIntensity.sedentary;
    if (magnitude < 1.5) return ActivityIntensity.light;
    if (magnitude < 3.0) return ActivityIntensity.moderate;
    if (magnitude < 6.0) return ActivityIntensity.vigorous;
    return ActivityIntensity.veryVigorous;
  }
}

enum ActivityIntensity { sedentary, light, moderate, vigorous, veryVigorous }

// ============== ACTIVITY ==============
class ActivityReading {
  final DateTime timestamp;
  final int steps;
  final double calories;
  final int activeMinutes;
  final ActivityType type;
  final ActivityIntensity intensity;
  final int? avgHeartRate;
  final double? distance;

  ActivityReading({
    required this.timestamp,
    required this.steps,
    required this.calories,
    required this.activeMinutes,
    required this.type,
    required this.intensity,
    this.avgHeartRate,
    this.distance,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'steps': steps,
    'calories': calories,
    'activeMinutes': activeMinutes,
    'type': type.index,
    'intensity': intensity.index,
    'avgHeartRate': avgHeartRate,
    'distance': distance,
  };
}

enum ActivityType {
  unknown,
  walking,
  running,
  cycling,
  swimming,
  workout,
  yoga,
  sleep,
  driving,
  stationary;

  String get displayName {
    switch (this) {
      case ActivityType.unknown: return 'Unknown';
      case ActivityType.walking: return 'Walking';
      case ActivityType.running: return 'Running';
      case ActivityType.cycling: return 'Cycling';
      case ActivityType.swimming: return 'Swimming';
      case ActivityType.workout: return 'Workout';
      case ActivityType.yoga: return 'Yoga';
      case ActivityType.sleep: return 'Sleep';
      case ActivityType.driving: return 'Driving';
      case ActivityType.stationary: return 'Stationary';
    }
  }

  String get icon {
    switch (this) {
      case ActivityType.walking: return '🚶';
      case ActivityType.running: return '🏃';
      case ActivityType.cycling: return '🚴';
      case ActivityType.swimming: return '🏊';
      case ActivityType.workout: return '💪';
      case ActivityType.yoga: return '🧘';
      case ActivityType.sleep: return '😴';
      case ActivityType.driving: return '🚗';
      case ActivityType.stationary: return '🧍';
      default: return '❓';
    }
  }
}

// ============== CALORIES ==============
class CaloriesData {
  final DateTime timestamp;
  final double totalCalories;
  final double activeCalories;
  final double bmr; // Basal Metabolic Rate
  final double goal;

  CaloriesData({
    required this.timestamp,
    required this.totalCalories,
    required this.activeCalories,
    required this.bmr,
    this.goal = 2000,
  });

  double get progressPercent => (totalCalories / goal).clamp(0.0, 2.0);
  double get restingCalories => totalCalories - activeCalories;

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'totalCalories': totalCalories,
    'activeCalories': activeCalories,
    'bmr': bmr,
    'goal': goal,
  };
}

// ============== RESPIRATORY RATE ==============
class RespiratoryReading {
  final DateTime timestamp;
  final double breathsPerMinute;
  final RespiratoryStatus status;

  RespiratoryReading({
    required this.timestamp,
    required this.breathsPerMinute,
  }) : status = RespiratoryStatus.fromRate(breathsPerMinute);

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'breathsPerMinute': breathsPerMinute,
    'status': status.index,
  };
}

enum RespiratoryStatus {
  low,      // < 12 breaths/min
  normal,   // 12-20 breaths/min
  elevated, // 20-25 breaths/min
  high;     // > 25 breaths/min

  static RespiratoryStatus fromRate(double rate) {
    if (rate < 12) return RespiratoryStatus.low;
    if (rate < 20) return RespiratoryStatus.normal;
    if (rate < 25) return RespiratoryStatus.elevated;
    return RespiratoryStatus.high;
  }
}

// ============== SLEEP ==============
class SleepSession {
  final String id;
  final DateTime bedTime;
  final DateTime wakeTime;
  final Duration totalDuration;
  final Duration awakeDuration;
  final Duration lightDuration;
  final Duration deepDuration;
  final Duration remDuration;
  final int sleepScore;
  final int efficiency;
  final int wakeEvents;
  final List<SleepStage> stages;
  final int? avgHeartRate;
  final int? minHeartRate;
  final double? avgHRV;
  final double? avgRespiratoryRate;
  final double? avgSpO2;

  SleepSession({
    required this.id,
    required this.bedTime,
    required this.wakeTime,
    required this.totalDuration,
    required this.awakeDuration,
    required this.lightDuration,
    required this.deepDuration,
    required this.remDuration,
    required this.sleepScore,
    required this.efficiency,
    required this.wakeEvents,
    required this.stages,
    this.avgHeartRate,
    this.minHeartRate,
    this.avgHRV,
    this.avgRespiratoryRate,
    this.avgSpO2,
  });

  // Convenience getters for UI
  DateTime get startTime => bedTime;
  DateTime get endTime => wakeTime;
  Duration get duration => totalDuration;
  int get sleepPerformance => sleepScore;
  
  double get restorativeHours => 
    (deepDuration.inMinutes + remDuration.inMinutes) / 60.0;

  double get hoursSlept => 
    (totalDuration.inMinutes - awakeDuration.inMinutes) / 60.0;

  int get awakePercentage => 
    (awakeDuration.inMinutes / totalDuration.inMinutes * 100).round();
  
  int get lightPercentage => 
    (lightDuration.inMinutes / totalDuration.inMinutes * 100).round();
  
  int get deepPercentage => 
    (deepDuration.inMinutes / totalDuration.inMinutes * 100).round();
  
  int get remPercentage => 
    (remDuration.inMinutes / totalDuration.inMinutes * 100).round();

  double get deepPercent => 
    deepDuration.inMinutes / (totalDuration.inMinutes - awakeDuration.inMinutes) * 100;

  double get remPercent => 
    remDuration.inMinutes / (totalDuration.inMinutes - awakeDuration.inMinutes) * 100;

  SleepQuality get quality {
    if (sleepScore >= 85) return SleepQuality.excellent;
    if (sleepScore >= 70) return SleepQuality.good;
    if (sleepScore >= 50) return SleepQuality.fair;
    return SleepQuality.poor;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'bedTime': bedTime.toIso8601String(),
    'wakeTime': wakeTime.toIso8601String(),
    'totalDuration': totalDuration.inMinutes,
    'awakeDuration': awakeDuration.inMinutes,
    'lightDuration': lightDuration.inMinutes,
    'deepDuration': deepDuration.inMinutes,
    'remDuration': remDuration.inMinutes,
    'sleepScore': sleepScore,
    'efficiency': efficiency,
    'wakeEvents': wakeEvents,
    'avgHeartRate': avgHeartRate,
    'minHeartRate': minHeartRate,
    'avgHRV': avgHRV,
    'avgRespiratoryRate': avgRespiratoryRate,
    'avgSpO2': avgSpO2,
  };
}

class SleepStage {
  final DateTime startTime;
  final DateTime endTime;
  final SleepStageType type;

  SleepStage({
    required this.startTime,
    required this.endTime,
    required this.type,
  });

  Duration get duration => endTime.difference(startTime);
}

enum SleepStageType { awake, light, deep, rem }

enum SleepQuality { poor, fair, good, excellent }

// ============== STRESS ==============
class StressReading {
  final DateTime timestamp;
  final int level; // 0-100
  final StressLevel status;
  final double? hrv;
  final int? heartRate;

  StressReading({
    required this.timestamp,
    required this.level,
    this.hrv,
    this.heartRate,
  }) : status = StressLevel.fromValue(level);

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'level': level,
    'status': status.index,
    'hrv': hrv,
    'heartRate': heartRate,
  };
}

enum StressLevel {
  relaxed,   // 0-25
  normal,    // 26-50
  medium,    // 51-75
  high;      // 76-100

  static StressLevel fromValue(int level) {
    if (level <= 25) return StressLevel.relaxed;
    if (level <= 50) return StressLevel.normal;
    if (level <= 75) return StressLevel.medium;
    return StressLevel.high;
  }

  String get displayName {
    switch (this) {
      case StressLevel.relaxed: return 'Relaxed';
      case StressLevel.normal: return 'Normal';
      case StressLevel.medium: return 'Medium';
      case StressLevel.high: return 'High';
    }
  }
}

// ============== DAILY SUMMARY ==============
class DailySummary {
  final DateTime date;
  final int recoveryScore;
  final double strainScore;
  final int? sleepScore;
  final int avgHR;
  final int restingHR;
  final int maxHR;
  final double avgHRV;
  final int steps;
  final double distance;
  final double calories;
  final double activeCalories;
  final int activeMinutes;
  final int floors;
  final double? avgSpO2;
  final double? avgTemperature;
  final double? avgRespiratoryRate;
  final int? avgStress;
  final SleepSession? sleepSession;
  final List<ActivityReading> activities;
  final Map<HeartRateZone, Duration> timeInZones;

  DailySummary({
    required this.date,
    required this.recoveryScore,
    required this.strainScore,
    this.sleepScore,
    required this.avgHR,
    required this.restingHR,
    required this.maxHR,
    required this.avgHRV,
    required this.steps,
    required this.distance,
    required this.calories,
    required this.activeCalories,
    required this.activeMinutes,
    this.floors = 0,
    this.avgSpO2,
    this.avgTemperature,
    this.avgRespiratoryRate,
    this.avgStress,
    this.sleepSession,
    this.activities = const [],
    this.timeInZones = const {},
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'recoveryScore': recoveryScore,
    'strainScore': strainScore,
    'sleepScore': sleepScore,
    'avgHR': avgHR,
    'restingHR': restingHR,
    'maxHR': maxHR,
    'avgHRV': avgHRV,
    'steps': steps,
    'distance': distance,
    'calories': calories,
    'activeCalories': activeCalories,
    'activeMinutes': activeMinutes,
    'floors': floors,
    'avgSpO2': avgSpO2,
    'avgTemperature': avgTemperature,
    'avgRespiratoryRate': avgRespiratoryRate,
    'avgStress': avgStress,
  };

  static DailySummary empty(DateTime date) => DailySummary(
    date: date,
    recoveryScore: 0,
    strainScore: 0,
    avgHR: 0,
    restingHR: 0,
    maxHR: 0,
    avgHRV: 0,
    steps: 0,
    distance: 0,
    calories: 0,
    activeCalories: 0,
    activeMinutes: 0,
  );
}

// ============== HEALTH SNAPSHOT ==============
class HealthSnapshot {
  final DateTime timestamp;
  final bool isConnected;
  final String? deviceName;
  final int? batteryLevel;
  
  // Real-time vitals
  final int currentHR;
  final double? currentHRV;
  final int? currentSpO2;
  final double? currentTemperature;
  final double? currentRespiratoryRate;
  final int? currentStress;
  
  // Today's metrics
  final int todaySteps;
  final double todayDistance;
  final double todayCalories;
  final double todayActiveCalories;
  final int todayActiveMinutes;
  final double currentStrain;
  final int? recoveryScore;
  final int? sleepScore;
  
  // Activity
  final ActivityType currentActivity;
  final Duration activityDuration;

  HealthSnapshot({
    required this.timestamp,
    required this.isConnected,
    this.deviceName,
    this.batteryLevel,
    required this.currentHR,
    this.currentHRV,
    this.currentSpO2,
    this.currentTemperature,
    this.currentRespiratoryRate,
    this.currentStress,
    required this.todaySteps,
    required this.todayDistance,
    required this.todayCalories,
    required this.todayActiveCalories,
    required this.todayActiveMinutes,
    required this.currentStrain,
    this.recoveryScore,
    this.sleepScore,
    this.currentActivity = ActivityType.unknown,
    this.activityDuration = Duration.zero,
  });

  HealthSnapshot copyWith({
    DateTime? timestamp,
    bool? isConnected,
    String? deviceName,
    int? batteryLevel,
    int? currentHR,
    double? currentHRV,
    int? currentSpO2,
    double? currentTemperature,
    double? currentRespiratoryRate,
    int? currentStress,
    int? todaySteps,
    double? todayDistance,
    double? todayCalories,
    double? todayActiveCalories,
    int? todayActiveMinutes,
    double? currentStrain,
    int? recoveryScore,
    int? sleepScore,
    ActivityType? currentActivity,
    Duration? activityDuration,
  }) {
    return HealthSnapshot(
      timestamp: timestamp ?? this.timestamp,
      isConnected: isConnected ?? this.isConnected,
      deviceName: deviceName ?? this.deviceName,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      currentHR: currentHR ?? this.currentHR,
      currentHRV: currentHRV ?? this.currentHRV,
      currentSpO2: currentSpO2 ?? this.currentSpO2,
      currentTemperature: currentTemperature ?? this.currentTemperature,
      currentRespiratoryRate: currentRespiratoryRate ?? this.currentRespiratoryRate,
      currentStress: currentStress ?? this.currentStress,
      todaySteps: todaySteps ?? this.todaySteps,
      todayDistance: todayDistance ?? this.todayDistance,
      todayCalories: todayCalories ?? this.todayCalories,
      todayActiveCalories: todayActiveCalories ?? this.todayActiveCalories,
      todayActiveMinutes: todayActiveMinutes ?? this.todayActiveMinutes,
      currentStrain: currentStrain ?? this.currentStrain,
      recoveryScore: recoveryScore ?? this.recoveryScore,
      sleepScore: sleepScore ?? this.sleepScore,
      currentActivity: currentActivity ?? this.currentActivity,
      activityDuration: activityDuration ?? this.activityDuration,
    );
  }

  static HealthSnapshot empty() => HealthSnapshot(
    timestamp: DateTime.now(),
    isConnected: false,
    currentHR: 0,
    todaySteps: 0,
    todayDistance: 0,
    todayCalories: 0,
    todayActiveCalories: 0,
    todayActiveMinutes: 0,
    currentStrain: 0,
  );
}

// ============== USER PROFILE ==============
class UserHealthProfilee {
  final int age;
  final double heightCm;
  final double weightKg;
  final Gender gender;
  final int maxHR;
  final int restingHR;
  final double baselineHRV;
  final double sleepNeedHours;
  final int stepsGoal;
  final double caloriesGoal;
  final int activeMinutesGoal;

  UserHealthProfilee({
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.gender,
    int? maxHR,
    this.restingHR = 60,
    this.baselineHRV = 50,
    this.sleepNeedHours = 7.5,
    this.stepsGoal = 10000,
    this.caloriesGoal = 2000,
    this.activeMinutesGoal = 30,
  }) : maxHR = maxHR ?? (220 - age);

  /// Calculate BMR using Mifflin-St Jeor equation
  double get bmr {
    if (gender == Gender.male) {
      return 10 * weightKg + 6.25 * heightCm - 5 * age + 5;
    } else {
      return 10 * weightKg + 6.25 * heightCm - 5 * age - 161;
    }
  }

  /// Calculate BMI
  double get bmi => weightKg / ((heightCm / 100) * (heightCm / 100));

  Map<String, dynamic> toJson() => {
    'age': age,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'gender': gender.index,
    'maxHR': maxHR,
    'restingHR': restingHR,
    'baselineHRV': baselineHRV,
    'sleepNeedHours': sleepNeedHours,
    'stepsGoal': stepsGoal,
    'caloriesGoal': caloriesGoal,
    'activeMinutesGoal': activeMinutesGoal,
  };

  factory UserHealthProfilee.fromJson(Map<String, dynamic> json) => UserHealthProfilee(
    age: json['age'],
    heightCm: json['heightCm'],
    weightKg: json['weightKg'],
    gender: Gender.values[json['gender']],
    maxHR: json['maxHR'],
    restingHR: json['restingHR'] ?? 60,
    baselineHRV: json['baselineHRV'] ?? 50,
    sleepNeedHours: json['sleepNeedHours'] ?? 7.5,
    stepsGoal: json['stepsGoal'] ?? 10000,
    caloriesGoal: json['caloriesGoal'] ?? 2000,
    activeMinutesGoal: json['activeMinutesGoal'] ?? 30,
  );

  static UserHealthProfilee defaultProfilee() => UserHealthProfilee(
    age: 30,
    heightCm: 175,
    weightKg: 70,
    gender: Gender.male,
  );
}

enum Gender { male, female, other }
