/// Plan Models - User plans and goals

enum WeightGoal {
  lose, // Ozmoqchi
  maintain, // Saqlash
  gain; // Semirmoqchi

  String get displayName {
    switch (this) {
      case WeightGoal.lose:
        return 'Vazn yo\'qotish';
      case WeightGoal.maintain:
        return 'Vazn saqlash';
      case WeightGoal.gain:
        return 'Vazn oshirish';
    }
  }
}

class UserPlan {
  final WeightGoal weightGoal;
  final double? targetWeight;
  final double dailyCalorieGoal;
  final double? weeklyWeightChangeGoal; // kg per week
  final List<String> focusAreas; // e.g., ['Recovery', 'Sleep', 'Strain']
  final Map<String, dynamic> customGoals;

  UserPlan({
    required this.weightGoal,
    this.targetWeight,
    required this.dailyCalorieGoal,
    this.weeklyWeightChangeGoal,
    this.focusAreas = const [],
    this.customGoals = const {},
  });

  Map<String, dynamic> toJson() => {
    'weightGoal': weightGoal.name,
    'targetWeight': targetWeight,
    'dailyCalorieGoal': dailyCalorieGoal,
    'weeklyWeightChangeGoal': weeklyWeightChangeGoal,
    'focusAreas': focusAreas,
    'customGoals': customGoals,
  };

  factory UserPlan.fromJson(Map<String, dynamic> json) => UserPlan(
    weightGoal: WeightGoal.values.firstWhere(
      (e) => e.name == json['weightGoal'],
      orElse: () => WeightGoal.maintain,
    ),
    targetWeight: json['targetWeight']?.toDouble(),
    dailyCalorieGoal: json['dailyCalorieGoal']?.toDouble() ?? 2000.0,
    weeklyWeightChangeGoal: json['weeklyWeightChangeGoal']?.toDouble(),
    focusAreas: List<String>.from(json['focusAreas'] ?? []),
    customGoals: Map<String, dynamic>.from(json['customGoals'] ?? {}),
  );

  static UserPlan defaultPlan() => UserPlan(
    weightGoal: WeightGoal.maintain,
    dailyCalorieGoal: 2000.0,
  );
}

