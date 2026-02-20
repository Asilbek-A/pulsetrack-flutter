/// WHOOP-style progressive metric unlock system.
///
/// Unlock schedule:
///   Day 0  → Heart Rate, Calories, Steps, Activity, Strain (immediate)
///   Day 1  → Sleep, Recovery, HRV, RHR, Respiratory Rate (after first sleep)
///   Day 14 → Sleep Coach, HRV Baseline (personalized insights)
///   Day 30 → Skin Temperature baseline, SpO2 trends, Health Monitor
///   Day 33 → Biological Age (WHOOP Age)
library;

class MetricUnlock {
  final String key;
  final String name;
  final String description;
  final int requiredDays;
  final String icon;

  const MetricUnlock({
    required this.key,
    required this.name,
    required this.description,
    required this.requiredDays,
    required this.icon,
  });
}

class MetricUnlockService {
  // ─── Unlock thresholds ────────────────────────────────────────────────────

  /// Day 0 — immediate, as soon as device is worn
  static const int kHeartRateDays = 0;
  static const int kCaloriesDays = 0;
  static const int kStepsDays = 0;
  static const int kActivityDays = 0;

  /// Day 0 — Strain starts accumulating immediately
  static const int kStrainDays = 0;

  /// Day 1 — after first complete sleep session (next morning)
  static const int kSleepDays = 1;
  static const int kRecoveryDays = 1;
  static const int kHRVDays = 1;
  static const int kRespiratoryRateDays = 1;
  static const int kRHRDays = 1;
  static const int kSleepStageDays = 1;

  /// Day 14 — personalized recommendations require sufficient data
  static const int kSleepCoachDays = 14;
  static const int kHRVBaselineDays = 14;

  /// Day 30 — long-term baseline required
  static const int kSpO2Days = 30;
  static const int kTemperatureDays = 30;
  static const int kHealthMonitorDays = 30;

  /// Day 33 — full biological age analysis
  static const int kBiologicalAgeDays = 33;

  // ─── Metrics list ─────────────────────────────────────────────────────────
  static const List<MetricUnlock> allMetrics = [
    MetricUnlock(
      key: 'heart_rate',
      name: 'Heart Rate',
      description: 'Real-time heart rate monitoring',
      requiredDays: kHeartRateDays,
      icon: '❤️',
    ),
    MetricUnlock(
      key: 'strain',
      name: 'Strain',
      description: 'Daily cardiovascular load — starts accumulating as soon as you put on your device.',
      requiredDays: kStrainDays,
      icon: '⚡',
    ),
    MetricUnlock(
      key: 'sleep',
      name: 'Sleep',
      description: 'Sleep performance and stages. Unlocks after your first complete sleep session.',
      requiredDays: kSleepDays,
      icon: '😴',
    ),
    MetricUnlock(
      key: 'recovery',
      name: 'Recovery',
      description: 'How recovered your body is. Calculated each morning based on HRV, resting HR, and sleep quality.',
      requiredDays: kRecoveryDays,
      icon: '🔋',
    ),
    MetricUnlock(
      key: 'hrv',
      name: 'HRV',
      description: 'Heart Rate Variability — a key indicator of your nervous system balance and readiness.',
      requiredDays: kHRVDays,
      icon: '📈',
    ),
    MetricUnlock(
      key: 'respiratory',
      name: 'Respiratory Rate',
      description: 'Breaths per minute during sleep. Measured automatically while you sleep.',
      requiredDays: kRespiratoryRateDays,
      icon: '🌬️',
    ),
    MetricUnlock(
      key: 'sleep_coach',
      name: 'Sleep Coach',
      description: 'Personalized sleep recommendations based on your sleep patterns. Requires 14 days of data.',
      requiredDays: kSleepCoachDays,
      icon: '🌙',
    ),
    MetricUnlock(
      key: 'spo2',
      name: 'Blood Oxygen (SpO₂)',
      description: 'Blood oxygen level trends. Requires 30 days of data to establish your baseline.',
      requiredDays: kSpO2Days,
      icon: '💧',
    ),
    MetricUnlock(
      key: 'temperature',
      name: 'Skin Temperature',
      description: 'Skin temperature deviations from your 30-day personal baseline.',
      requiredDays: kTemperatureDays,
      icon: '🌡️',
    ),
    MetricUnlock(
      key: 'health_monitor',
      name: 'Health Monitor',
      description: 'Comprehensive monitoring of all vital signs and health trends.',
      requiredDays: kHealthMonitorDays,
      icon: '🏥',
    ),
    MetricUnlock(
      key: 'biological_age',
      name: 'Biological Age',
      description: 'Your WHOOP Age — calculated from 33 days of comprehensive health data.',
      requiredDays: kBiologicalAgeDays,
      icon: '🧬',
    ),
  ];

  // ─── Helper methods ────────────────────────────────────────────────────────

  /// Is this metric unlocked?
  static bool isUnlocked(int daysCollected, int requiredDays) {
    return daysCollected >= requiredDays;
  }

  /// How many days remaining?
  static int daysRemaining(int daysCollected, int requiredDays) {
    if (requiredDays == 0) return 0;
    return (requiredDays - daysCollected).clamp(0, requiredDays);
  }

  /// Progress towards unlock (0.0 – 1.0)
  static double progress(int daysCollected, int requiredDays) {
    if (requiredDays == 0) return 1.0;
    return (daysCollected / requiredDays).clamp(0.0, 1.0);
  }

  /// Calibration phase name
  static String calibrationPhase(int daysCollected) {
    if (daysCollected < 1) return 'Getting started';
    if (daysCollected < 14) return 'Building baseline';
    if (daysCollected < 30) return 'Calibrating';
    if (daysCollected < 33) return 'Finalizing';
    return 'Fully calibrated';
  }
}
