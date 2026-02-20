import '../api_client.dart';

class UserService {
  final ApiClient _apiClient = ApiClient.instance;

  /// Get current user profile
  Future<Map<String, dynamic>?> getProfilee() async {
    try {
      final response = await _apiClient.dio.get('/users/me');
      return response.data as Map<String, dynamic>;
    } catch (e) {
      print('Error getting profile: $e');
      return null;
    }
  }

  /// Update user profile
  Future<Map<String, dynamic>?> updateProfilee({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? gender,
    DateTime? birthDate,
    double? heightCm,
    double? weightKg,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (firstName != null) data['firstName'] = firstName;
      if (lastName != null) data['lastName'] = lastName;
      if (email != null) data['email'] = email;
      if (phone != null) data['phone'] = phone;
      if (gender != null) data['gender'] = gender;
      if (birthDate != null) data['birthDate'] = birthDate.toIso8601String();
      if (heightCm != null) data['heightCm'] = heightCm;
      if (weightKg != null) data['weightKg'] = weightKg;

      final response = await _apiClient.dio.put('/users/me', data: data);
      return response.data as Map<String, dynamic>;
    } catch (e) {
      print('Error updating profile: $e');
      return null;
    }
  }

  /// Update notification settings
  Future<void> updateNotificationSettings({
    bool? pushEnabled,
    bool? emailEnabled,
    bool? smsEnabled,
    bool? workoutReminders,
    bool? recoveryAlerts,
    bool? sleepReminders,
  }) async {
    try {
      await _apiClient.dio.put('/users/me/settings', data: {
        'notifications': {
          'pushEnabled': pushEnabled,
          'emailEnabled': emailEnabled,
          'smsEnabled': smsEnabled,
          'workoutReminders': workoutReminders,
          'recoveryAlerts': recoveryAlerts,
          'sleepReminders': sleepReminders,
        },
      });
    } catch (e) {
      print('Error updating notification settings: $e');
    }
  }

  /// Update goals
  Future<void> updateGoals({
    int? dailySteps,
    int? weeklyWorkouts,
    double? targetRecovery,
    double? targetStrain,
    double? sleepHours,
  }) async {
    try {
      await _apiClient.dio.put('/users/me/goals', data: {
        'dailySteps': dailySteps,
        'weeklyWorkouts': weeklyWorkouts,
        'targetRecovery': targetRecovery,
        'targetStrain': targetStrain,
        'sleepHours': sleepHours,
      });
    } catch (e) {
      print('Error updating goals: $e');
    }
  }
}

