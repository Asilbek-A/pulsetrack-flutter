import '../models/age_models.dart';
import '../models/health_data.dart';

/// Biological age calculation service — WHOOP-style
/// Faqat WHOOP ishlatadigan faktorlar: HRV, RHR, Recovery, Sleep, Strain, SpO2, Nafas tezligi
/// 33 kunlik o'rtacha real sensor ma'lumotlari asosida hisoblaydi.
class AgeCalculationService {
  BiologicalAge? calculateBiologicalAge({
    required int chronologicalAge,
    // ── 33-kunlik o'rtacha qiymatlar ──────────────────────────────
    required double? currentHRV,        // 33-kun avg HRV (ms)
    required int restingHR,             // 33-kun avg Resting HR (bpm)
    required int? recoveryScore,        // 33-kun avg Recovery (0-100)
    required double? sleepScore,        // 33-kun avg Sleep score (0-100)
    required double? strainScore,       // 33-kun avg Strain (0-21)
    required double? avgHRV,            // alias for currentHRV
    required int? avgRestingHR,         // 33-kun avg RHR
    required List<SleepSession>? recentSleepSessions, // 33-kun uyqu sessiyalari
    required double? avgSpO2,           // 33-kun avg qon kislorodi (%)
    required double? avgRespiratoryRate, // 33-kun avg nafas tezligi (uyqudagi)
    int daysOfData = 0,                 // haqiqiy yig'ilgan kun soni
  }) {
    // ── Minimum real sensor ma'lumoti tekshiruvi ─────────────────
    int realSources = 0;
    if ((currentHRV ?? avgHRV ?? 0) > 0) realSources++;
    if (recoveryScore != null && recoveryScore > 0) realSources++;
    if (recentSleepSessions != null && recentSleepSessions.length >= 3) realSources++;
    if ((avgSpO2 ?? 0) > 0) realSources++;
    if ((avgRespiratoryRate ?? 0) > 0) realSources++;
    if (daysOfData >= 7) realSources++;

    if (realSources < 3) return null;

    final factors = <String, double>{};
    double bioAge = chronologicalAge.toDouble();

    // ═══════════════════════════════════════════════════════════════
    // 1. HRV — eng muhim metrika (33-kunlik o'rtacha)
    //    WHOOP: HRV baseline'dan og'ish ±2.5 yil ta'sir qiladi
    //    Ilmiy asos: yuqori HRV = yaxshi vagal tonus = biologik yoshlik
    // ═══════════════════════════════════════════════════════════════
    final hrv = (currentHRV ?? avgHRV ?? 0);
    if (hrv > 0) {
      // Yoshga qarab optimal HRV o'zgaradi:
      // 20-yosh: ~65ms, 30-yosh: ~55ms, 40-yosh: ~45ms, 50-yosh: ~35ms
      final ageAdjustedOptimal = (80.0 - chronologicalAge * 0.5).clamp(25.0, 80.0);
      final ratio = hrv / ageAdjustedOptimal;
      final impact = ratio >= 1.0
          ? (-(ratio - 1.0) * 5.0).clamp(-2.5, 0.0)   // yuqori HRV = yoshroq
          : ((1.0 - ratio) * 5.0).clamp(0.0, 2.5);    // past HRV = kattaroq
      if (impact != 0) {
        factors['HRV'] = impact;
        bioAge += impact;
      }
    }

    // ═══════════════════════════════════════════════════════════════
    // 2. Resting HR — 33-kunlik o'rtacha
    //    WHOOP: past RHR = kuchli yurak = yoshlik belgisi
    //    Elite sportchilar 40-50 bpm → 2 yosh yoshroq
    // ═══════════════════════════════════════════════════════════════
    final rhr = (avgRestingHR ?? restingHR).clamp(30, 120);
    final double rhrImpact;
    if (rhr <= 45) {
      rhrImpact = -2.0; // Elite sportchi
    } else if (rhr <= 55) {
      rhrImpact = -1.0; // Yaxshi
    } else if (rhr <= 65) {
      rhrImpact = 0.0;  // Normal
    } else if (rhr <= 75) {
      rhrImpact = 0.8;  // Yuqoriroq
    } else if (rhr <= 85) {
      rhrImpact = 1.5;  // Yomon
    } else {
      rhrImpact = 2.0;  // Juda yuqori
    }
    if (rhrImpact != 0) {
      factors['RestingHR'] = rhrImpact;
      bioAge += rhrImpact;
    }

    // ═══════════════════════════════════════════════════════════════
    // 3. Recovery Score — 33-kunlik o'rtacha
    //    WHOOP: doimiy yuqori recovery = yosh organizm belgisi
    // ═══════════════════════════════════════════════════════════════
    if (recoveryScore != null && recoveryScore > 0) {
      final rs = recoveryScore.clamp(0, 100);
      final double impact;
      if (rs >= 85) {
        impact = -1.5;
      } else if (rs >= 70) {
        impact = -0.7;
      } else if (rs >= 50) {
        impact = 0.0;
      } else if (rs >= 33) {
        impact = 0.7;
      } else {
        impact = 1.5;
      }
      if (impact != 0) {
        factors['Recovery'] = impact;
        bioAge += impact;
      }
    }

    // ═══════════════════════════════════════════════════════════════
    // 4. Uyqu — 33-kunlik o'rtacha sessiyalar (WHOOP Sleep)
    //    4a. Davomiyligi  4b. Sifati (efficiency)  4c. Restorative (Deep+REM)
    // ═══════════════════════════════════════════════════════════════
    if (recentSleepSessions != null && recentSleepSessions.isNotEmpty) {
      // 4a. Uyqu davomiyligi
      final avgHours = recentSleepSessions
              .map((s) => s.hoursSlept)
              .reduce((a, b) => a + b) /
          recentSleepSessions.length;
      const targetHours = 7.5;
      final durationDiff = avgHours - targetHours;
      final durationImpact = durationDiff >= 0
          ? (-durationDiff * 0.4).clamp(-1.0, 0.0)
          : (-durationDiff * 0.8).clamp(0.0, 2.0);
      if (durationImpact != 0) {
        factors['SleepDuration'] = durationImpact;
        bioAge += durationImpact;
      }

      // 4b. Uyqu sifati (efficiency %)
      final avgEfficiency = recentSleepSessions
              .map((s) => s.efficiency.toDouble())
              .reduce((a, b) => a + b) /
          recentSleepSessions.length;
      final double effImpact;
      if (avgEfficiency >= 92) {
        effImpact = -1.0;
      } else if (avgEfficiency >= 85) {
        effImpact = -0.3;
      } else if (avgEfficiency >= 75) {
        effImpact = 0.0;
      } else if (avgEfficiency >= 65) {
        effImpact = 0.7;
      } else {
        effImpact = 1.2;
      }
      if (effImpact != 0) {
        factors['SleepQuality'] = effImpact;
        bioAge += effImpact;
      }

      // 4c. Restorative uyqu (Deep + REM) — tanani tiklovchi bosqichlar
      final avgRestorative = recentSleepSessions
              .map((s) => s.restorativeHours)
              .reduce((a, b) => a + b) /
          recentSleepSessions.length;
      final double restImpact;
      if (avgRestorative >= 2.5) {
        restImpact = -1.0;
      } else if (avgRestorative >= 1.8) {
        restImpact = -0.4;
      } else if (avgRestorative >= 1.2) {
        restImpact = 0.0;
      } else if (avgRestorative >= 0.7) {
        restImpact = 0.6;
      } else {
        restImpact = 1.2;
      }
      if (restImpact != 0) {
        factors['RestorativeSleep'] = restImpact;
        bioAge += restImpact;
      }
    }

    // ═══════════════════════════════════════════════════════════════
    // 5. Strain score — 33-kunlik o'rtacha (WHOOP Strain)
    //    Optimal strain: 8-14 (yetarli jismoniy faollik)
    //    Juda past (<5) = harakatsizlik, Juda yuqori (>18) = haddan ortiq
    // ═══════════════════════════════════════════════════════════════
    if (strainScore != null && strainScore > 0) {
      final double impact;
      if (strainScore >= 10 && strainScore <= 16) {
        impact = -0.8; // Optimal
      } else if (strainScore >= 7 && strainScore < 10) {
        impact = -0.3; // Yaxshi
      } else if (strainScore >= 5 && strainScore < 7) {
        impact = 0.3;  // Kam
      } else if (strainScore < 5) {
        impact = 1.0;  // Juda kam — harakatsiz hayot
      } else {
        impact = 0.5;  // Juda yuqori — ortiqcha zo'riqish
      }
      if (impact != 0) {
        factors['Strain'] = impact;
        bioAge += impact;
      }
    }

    // ═══════════════════════════════════════════════════════════════
    // 6. SpO2 — qon kislorodi to'yinganligi (WHOOP Health Monitor)
    //    Normal: ≥95%, past: <93% = nafas/yurak muammosi belgisi
    // ═══════════════════════════════════════════════════════════════
    if (avgSpO2 != null && avgSpO2 > 0) {
      final double impact;
      if (avgSpO2 >= 97) {
        impact = -0.5;
      } else if (avgSpO2 >= 95) {
        impact = 0.0;
      } else if (avgSpO2 >= 93) {
        impact = 0.5;
      } else {
        impact = 1.2;
      }
      if (impact != 0) {
        factors['SpO2'] = impact;
        bioAge += impact;
      }
    }

    // ═══════════════════════════════════════════════════════════════
    // 7. Nafas tezligi — uyqudagi o'rtacha (WHOOP Respiratory Rate)
    //    Normal: 12-20/min. Uyqudagi nafas eng muhim
    // ═══════════════════════════════════════════════════════════════
    if (avgRespiratoryRate != null && avgRespiratoryRate > 0) {
      final double impact;
      if (avgRespiratoryRate >= 12 && avgRespiratoryRate <= 16) {
        impact = -0.5; // Ideal
      } else if (avgRespiratoryRate > 16 && avgRespiratoryRate <= 20) {
        impact = 0.0;  // Normal
      } else if (avgRespiratoryRate > 20) {
        impact = 0.8;  // Tez — stress/kasallik belgisi
      } else {
        impact = 0.3;  // 12 dan past
      }
      if (impact != 0) {
        factors['RespiratoryRate'] = impact;
        bioAge += impact;
      }
    }

    // ── Age score (0-100, yuqori = biologik yoshroq) ──────────────
    final ageDiff = bioAge - chronologicalAge;
    // ±10 yillik farq normalized: 0 = +10 yosh, 100 = -10 yosh
    final ageScore = (50.0 - (ageDiff * 5.0)).clamp(0.0, 100.0);

    return BiologicalAge(
      calculatedAt: DateTime.now(),
      chronologicalAge: chronologicalAge,
      biologicalAge: bioAge.round(),
      ageScore: ageScore,
      factors: factors,
    );
  }
}
