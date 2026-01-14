/// Age Models - Biological age calculation based on health metrics

class BiologicalAge {
  final DateTime calculatedAt;
  final int chronologicalAge; // Real age from birth date
  final int biologicalAge; // Calculated biological age
  final double ageScore; // 0-100, higher = younger
  final Map<String, double> factors; // Contribution of each metric

  BiologicalAge({
    required this.calculatedAt,
    required this.chronologicalAge,
    required this.biologicalAge,
    required this.ageScore,
    required this.factors,
  });

  int get ageDifference => biologicalAge - chronologicalAge;
  
  String get ageStatus {
    if (ageDifference < -5) return 'Yoshroq';
    if (ageDifference < 0) return 'Biroz yoshroq';
    if (ageDifference == 0) return 'Normal';
    if (ageDifference <= 5) return 'Biroz kattaroq';
    return 'Kattaroq';
  }

  Map<String, dynamic> toJson() => {
    'calculatedAt': calculatedAt.toIso8601String(),
    'chronologicalAge': chronologicalAge,
    'biologicalAge': biologicalAge,
    'ageScore': ageScore,
    'factors': factors,
  };

  factory BiologicalAge.fromJson(Map<String, dynamic> json) => BiologicalAge(
    calculatedAt: DateTime.parse(json['calculatedAt']),
    chronologicalAge: json['chronologicalAge'],
    biologicalAge: json['biologicalAge'],
    ageScore: json['ageScore']?.toDouble() ?? 0.0,
    factors: Map<String, double>.from(json['factors'] ?? {}),
  );
}

