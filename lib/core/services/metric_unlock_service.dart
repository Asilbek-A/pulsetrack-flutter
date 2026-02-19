/// WHOOP-style progressive metric unlock system.
///
/// Har bir metrika foydalanuvchi ma'lumotlari to'planishi bilan ochiladi.
/// Kunlar soni [HealthDataProvider.daysOfData] dan olinadi.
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
  /// Darhol ochiq (kun 0)
  static const int kHeartRateDays = 0;
  static const int kCaloriesDays = 0;
  static const int kStepsDays = 0;
  static const int kActivityDays = 0;

  /// 3 kundan keyin
  static const int kRecoveryDays = 3;
  static const int kStrainDays = 3;
  static const int kHRVDays = 3;
  static const int kRespiratoryRateDays = 3;
  static const int kRHRDays = 3;

  /// 14 kundan keyin
  static const int kSleepCoachDays = 14;
  static const int kHRVBaselineDays = 14;
  static const int kSleepStageDays = 14;

  /// 30 kundan keyin
  static const int kSpO2Days = 30;
  static const int kTemperatureDays = 30;
  static const int kHealthMonitorDays = 30;

  /// 33 kundan keyin
  static const int kBiologicalAgeDays = 33;

  // ─── Metrika ro'yxati ──────────────────────────────────────────────────────
  static const List<MetricUnlock> allMetrics = [
    MetricUnlock(
      key: 'heart_rate',
      name: 'Yurak Urishi',
      description: 'Real-vaqt yurak urishi monitoringi',
      requiredDays: kHeartRateDays,
      icon: '❤️',
    ),
    MetricUnlock(
      key: 'recovery',
      name: 'Recovery Score',
      description: 'Tanangiz qanchalik tiklanganini ko\'rsatadi',
      requiredDays: kRecoveryDays,
      icon: '🔋',
    ),
    MetricUnlock(
      key: 'strain',
      name: 'Strain Score',
      description: 'Kunlik kardiovaskular yuklanma',
      requiredDays: kStrainDays,
      icon: '⚡',
    ),
    MetricUnlock(
      key: 'hrv',
      name: 'HRV',
      description: 'Yurak urishi variabelnosti (baseline)',
      requiredDays: kHRVDays,
      icon: '📈',
    ),
    MetricUnlock(
      key: 'respiratory',
      name: 'Nafas Olish Tezligi',
      description: 'Uyqudagi nafas olish tezligi',
      requiredDays: kRespiratoryRateDays,
      icon: '🌬️',
    ),
    MetricUnlock(
      key: 'sleep_coach',
      name: 'Sleep Coach',
      description: 'Shaxsiylashtirilgan uyqu tavsiyalari',
      requiredDays: kSleepCoachDays,
      icon: '🌙',
    ),
    MetricUnlock(
      key: 'spo2',
      name: 'Blood Oxygen (SpO₂)',
      description: 'Qon kislorod darajasi trendlari',
      requiredDays: kSpO2Days,
      icon: '💧',
    ),
    MetricUnlock(
      key: 'temperature',
      name: 'Teri Harorati',
      description: 'Harorat o\'zgarishlari va trendlari',
      requiredDays: kTemperatureDays,
      icon: '🌡️',
    ),
    MetricUnlock(
      key: 'health_monitor',
      name: 'Health Monitor',
      description: 'Barcha vital belgilar monitoringi',
      requiredDays: kHealthMonitorDays,
      icon: '🏥',
    ),
    MetricUnlock(
      key: 'biological_age',
      name: 'Biologik Yosh',
      description: '33 kunlik to\'liq tahlil asosida',
      requiredDays: kBiologicalAgeDays,
      icon: '🧬',
    ),
  ];

  // ─── Helper methods ────────────────────────────────────────────────────────

  /// Ushbu metrika ochilganmi?
  static bool isUnlocked(int daysCollected, int requiredDays) {
    return daysCollected >= requiredDays;
  }

  /// Qancha kun qoldi?
  static int daysRemaining(int daysCollected, int requiredDays) {
    if (requiredDays == 0) return 0;
    return (requiredDays - daysCollected).clamp(0, requiredDays);
  }

  /// Qancha foiz to'plangan? (0.0 – 1.0)
  static double progress(int daysCollected, int requiredDays) {
    if (requiredDays == 0) return 1.0;
    return (daysCollected / requiredDays).clamp(0.0, 1.0);
  }

  /// Kalibrlash bosqichi nomi
  static String calibrationPhase(int daysCollected) {
    if (daysCollected < 3) return 'Boshlang\'ich bosqich';
    if (daysCollected < 14) return 'Asosiy bosqich';
    if (daysCollected < 30) return 'Ilg\'or bosqich';
    if (daysCollected < 33) return 'Yakuniy bosqich';
    return 'To\'liq kalibrlangan';
  }
}
