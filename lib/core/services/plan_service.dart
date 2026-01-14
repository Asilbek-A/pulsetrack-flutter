import '../models/plan_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Service to manage user plans and calorie goals
class PlanService {
  static const String _planKey = 'user_plan';

  /// Get user plan
  Future<UserPlan> getPlan() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_planKey);
    if (jsonString == null) {
      return UserPlan.defaultPlan();
    }

    final json = jsonDecode(jsonString);
    return UserPlan.fromJson(json);
  }

  /// Save user plan
  Future<void> savePlan(UserPlan plan) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_planKey, jsonEncode(plan.toJson()));
  }

  /// Calculate daily calorie goal based on weight goal
  double calculateCalorieGoal({
    required double bmr,
    required WeightGoal weightGoal,
    required double? targetWeightChange, // kg per week
    required double currentWeight,
  }) {
    double baseCalories = bmr * 1.2; // Sedentary activity level

    if (weightGoal == WeightGoal.lose) {
      // 1 kg = ~7700 kcal
      // To lose 0.5 kg/week = -3850 kcal/week = -550 kcal/day
      final weeklyDeficit = (targetWeightChange ?? 0.5) * 7700;
      final dailyDeficit = weeklyDeficit / 7;
      return (baseCalories - dailyDeficit).clamp(bmr * 0.8, double.infinity);
    } else if (weightGoal == WeightGoal.gain) {
      // To gain 0.5 kg/week = +3850 kcal/week = +550 kcal/day
      final weeklySurplus = (targetWeightChange ?? 0.5) * 7700;
      final dailySurplus = weeklySurplus / 7;
      return baseCalories + dailySurplus;
    } else {
      // Maintain weight
      return baseCalories;
    }
  }

  /// Get calorie progress (0.0 to 1.0)
  double getCalorieProgress(double currentCalories, double goal) {
    return (currentCalories / goal).clamp(0.0, 1.0);
  }

  /// Get remaining calories
  double getRemainingCalories(double currentCalories, double goal) {
    return (goal - currentCalories).clamp(0.0, double.infinity);
  }
}

