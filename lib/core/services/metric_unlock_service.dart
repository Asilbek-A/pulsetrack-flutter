/// WHOOP-style progressive metric unlock system.
///
/// WHOOP'dagi haqiqiy ochilish tartibi:
///   Kun 0  → HR, Calories, Steps, Activity (darhol)
///   Kun 1  → Sleep, Recovery, Strain, HRV, RHR, Respiratory Rate
///             (birinchi uyqudan / birinchi kundan keyin)
///   Kun 14 → Sleep Coach, HRV Baseline (shaxsiy tavsiyalar)
///   Kun 30 → Skin Temperature baseline, SpO2 trends, Health Monitor
///   Kun 33 → Biological Age (WHOOP Age)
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

  /// Darhol ochiq (kun 0) — qurilma kiyilgandan boshlab
  static const int kHeartRateDays = 0;
  static const int kCaloriesDays = 0;
  static const int kStepsDays = 0;
  static const int kActivityDays = 0;

  /// Kun 0 — qurilma kiyilgandan darhol (ma'lumot to'plana boshlaydi)
  /// WHOOP: Strain qurilma kiyilgan zahoti hisoblana boshlaydi
  static const int kStrainDays = 0;

  /// Kun 1 — birinchi to'liq uyqudan KEYIN (ertalab)
  /// WHOOP: Sleep va Recovery faqat to'liq uyqu yig'ilgach ko'rinadi
  static const int kSleepDays = 1;
  static const int kRecoveryDays = 1;
  static const int kHRVDays = 1;
  static const int kRespiratoryRateDays = 1;
  static const int kRHRDays = 1;

  /// Kun 14 — shaxsiylashtirilgan tavsiyalar uchun
  static const int kSleepCoachDays = 14;
  static const int kHRVBaselineDays = 14;
  static const int kSleepStageDays = 1; // bosqichlar kun 1 da ko'rinadi

  /// Kun 30 — uzoq muddatli baseline kerak bo'lgan ko'rsatkichlar
  static const int kSpO2Days = 30;
  static const int kTemperatureDays = 30;
  static const int kHealthMonitorDays = 30;

  /// Kun 33 — to'liq biologik yosh tahlili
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
      key: 'sleep',
      name: 'Sleep',
      description: 'Birinchi uyqudan keyin ochiladi',
      requiredDays: kSleepDays,
      icon: '😴',
    ),
    MetricUnlock(
      key: 'recovery',
      name: 'Recovery Score',
      description: 'Birinchi uyqudan keyin tanangiz tiklanish %',
      requiredDays: kRecoveryDays,
      icon: '🔋',
    ),
    MetricUnlock(
      key: 'strain',
      name: 'Strain Score',
      description: 'Qurilma kiyilgandan boshlab hisoblana boshlaydi',
      requiredDays: kStrainDays,
      icon: '⚡',
    ),
    MetricUnlock(
      key: 'hrv',
      name: 'HRV',
      description: 'Yurak urishi variabelnosti',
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
      description: 'Shaxsiylashtirilgan uyqu tavsiyalari (14 kun)',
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
    if (daysCollected < 1) return 'Boshlang\'ich bosqich';
    if (daysCollected < 14) return 'Asosiy bosqich';
    if (daysCollected < 30) return 'Ilg\'or bosqich';
    if (daysCollected < 33) return 'Yakuniy bosqich';
    return 'To\'liq kalibrlangan';
  }
}
