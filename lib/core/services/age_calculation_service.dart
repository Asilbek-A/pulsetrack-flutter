import '../models/age_models.dart';
import '../models/health_data.dart';

/// Service to calculate biological age based on health metrics
class AgeCalculationService {
  /// Calculate biological age from health metrics
  /// Requires at least 7 days of data for accurate calculation
  BiologicalAge? calculateBiologicalAge({
    required int chronologicalAge,
    required double? currentHRV,
    required int restingHR,
    required int? recoveryScore,
    required double? sleepScore,
    required double? strainScore,
    required double? avgHRV,
    required int? avgRestingHR,
    required List<SleepSession>? recentSleepSessions,
    required double bmi,
    required int avgSteps,
  }) {
    // Need at least some data to calculate
    if (currentHRV == null && avgHRV == null) {
      return null;
    }

    final factors = <String, double>{};
    int biologicalAge = chronologicalAge;

    // HRV Factor (30% weight)
    final hrv = currentHRV ?? avgHRV ?? 50.0;
    final hrvAge = _calculateHRVAge(hrv, chronologicalAge);
    factors['HRV'] = (hrvAge - chronologicalAge).toDouble();
    biologicalAge = (biologicalAge * 0.7 + hrvAge * 0.3).round();

    // Resting HR Factor (20% weight)
    final rhr = avgRestingHR ?? restingHR;
    final rhrAge = _calculateRestingHRAge(rhr, chronologicalAge);
    factors['RestingHR'] = (rhrAge - chronologicalAge).toDouble();
    biologicalAge = (biologicalAge * 0.8 + rhrAge * 0.2).round();

    // Recovery Score Factor (20% weight)
    if (recoveryScore != null) {
      final recoveryAge = _calculateRecoveryAge(recoveryScore, chronologicalAge);
      factors['Recovery'] = (recoveryAge - chronologicalAge).toDouble();
      biologicalAge = (biologicalAge * 0.8 + recoveryAge * 0.2).round();
    }

    // Sleep Quality Factor (15% weight)
    if (sleepScore != null && recentSleepSessions != null && recentSleepSessions.isNotEmpty) {
      final avgSleepScore = recentSleepSessions
          .map((s) => s.sleepScore.toDouble())
          .reduce((a, b) => a + b) / recentSleepSessions.length;
      final sleepAge = _calculateSleepAge(avgSleepScore, chronologicalAge);
      factors['Sleep'] = (sleepAge - chronologicalAge).toDouble();
      biologicalAge = (biologicalAge * 0.85 + sleepAge * 0.15).round();
    }

    // BMI Factor (10% weight)
    final bmiAge = _calculateBMIAge(bmi, chronologicalAge);
    factors['BMI'] = (bmiAge - chronologicalAge).toDouble();
    biologicalAge = (biologicalAge * 0.9 + bmiAge * 0.1).round();

    // Activity Factor (5% weight)
    final activityAge = _calculateActivityAge(avgSteps, chronologicalAge);
    factors['Activity'] = (activityAge - chronologicalAge).toDouble();
    biologicalAge = (biologicalAge * 0.95 + activityAge * 0.05).round();

    // Calculate age score (0-100, higher = younger)
    final ageDiff = biologicalAge - chronologicalAge;
    final ageScore = (50.0 - (ageDiff * 2.0)).clamp(0.0, 100.0);

    return BiologicalAge(
      calculatedAt: DateTime.now(),
      chronologicalAge: chronologicalAge,
      biologicalAge: biologicalAge,
      ageScore: ageScore,
      factors: factors,
    );
  }

  int _calculateHRVAge(double hrv, int baseAge) {
    // Higher HRV = younger
    // Normal HRV range: 20-100ms
    // Optimal for age: ~50ms baseline
    if (hrv >= 60) return baseAge - 5; // Excellent
    if (hrv >= 50) return baseAge - 2; // Good
    if (hrv >= 40) return baseAge; // Normal
    if (hrv >= 30) return baseAge + 3; // Below average
    return baseAge + 7; // Poor
  }

  int _calculateRestingHRAge(int rhr, int baseAge) {
    // Lower RHR = younger (better cardiovascular health)
    if (rhr <= 50) return baseAge - 3;
    if (rhr <= 60) return baseAge - 1;
    if (rhr <= 70) return baseAge;
    if (rhr <= 80) return baseAge + 2;
    return baseAge + 5;
  }

  int _calculateRecoveryAge(int recoveryScore, int baseAge) {
    // Higher recovery = younger
    if (recoveryScore >= 80) return baseAge - 4;
    if (recoveryScore >= 70) return baseAge - 2;
    if (recoveryScore >= 50) return baseAge;
    if (recoveryScore >= 30) return baseAge + 3;
    return baseAge + 6;
  }

  int _calculateSleepAge(double sleepScore, int baseAge) {
    // Higher sleep score = younger
    if (sleepScore >= 85) return baseAge - 3;
    if (sleepScore >= 75) return baseAge - 1;
    if (sleepScore >= 60) return baseAge;
    if (sleepScore >= 40) return baseAge + 2;
    return baseAge + 4;
  }

  int _calculateBMIAge(double bmi, int baseAge) {
    // Optimal BMI: 18.5-25
    if (bmi >= 18.5 && bmi <= 25) return baseAge - 1;
    if (bmi > 25 && bmi <= 30) return baseAge + 2;
    if (bmi > 30) return baseAge + 5;
    if (bmi < 18.5) return baseAge + 1;
    return baseAge;
  }

  int _calculateActivityAge(int avgSteps, int baseAge) {
    // More steps = younger
    if (avgSteps >= 10000) return baseAge - 2;
    if (avgSteps >= 7500) return baseAge;
    if (avgSteps >= 5000) return baseAge + 1;
    return baseAge + 3;
  }
}

