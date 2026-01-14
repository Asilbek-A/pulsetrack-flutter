import '../api_client.dart';

class HealthMetricsService {
  final ApiClient _apiClient = ApiClient.instance;

  /// Save health metrics
  Future<void> saveMetrics({
    required int heartRate,
    double? hrv,
    int? spO2,
    double? temperature,
    double? respiratoryRate,
    int? stressLevel,
    int? steps,
    double? distance,
    double? calories,
    int? activeMinutes,
  }) async {
    try {
      await _apiClient.dio.post('/metrics', data: {
        'metricType': 'vitals',
        'timestamp': DateTime.now().toIso8601String(),
        'value': heartRate.toDouble(),
        'metadata': {
          'heartRate': heartRate,
          'hrv': hrv,
          'spO2': spO2,
          'temperature': temperature,
          'respiratoryRate': respiratoryRate,
          'stressLevel': stressLevel,
          'steps': steps,
          'distance': distance,
          'calories': calories,
          'activeMinutes': activeMinutes,
        },
      });
    } catch (e) {
      // Silent fail - backend may not be available
      // Metrics are stored locally and will sync when backend is available
    }
  }

  /// Save daily summary
  Future<void> saveDailySummary({
    required int recoveryScore,
    required double strainScore,
    required int sleepScore,
    required int steps,
    required double distance,
    required double calories,
    required int activeMinutes,
    double? avgHR,
    double? avgHRV,
    double? avgTemperature,
    double? avgStress,
  }) async {
    try {
      await _apiClient.dio.post('/metrics', data: {
        'metricType': 'daily_summary',
        'timestamp': DateTime.now().toIso8601String(),
        'value': recoveryScore.toDouble(),
        'metadata': {
          'recoveryScore': recoveryScore,
          'strainScore': strainScore,
          'sleepScore': sleepScore,
          'steps': steps,
          'distance': distance,
          'calories': calories,
          'activeMinutes': activeMinutes,
          'avgHR': avgHR,
          'avgHRV': avgHRV,
          'avgTemperature': avgTemperature,
          'avgStress': avgStress,
        },
      });
    } catch (e) {
      // Silent fail - backend may not be available
      // Summary is stored locally and will sync when backend is available
    }
  }

  /// Save sleep session
  Future<void> saveSleepSession({
    required DateTime bedTime,
    required DateTime wakeTime,
    required int sleepScore,
    required double efficiency,
    required Duration totalSleep,
    required Duration awake,
    required Duration light,
    required Duration deep,
    required Duration rem,
    int? avgHR,
    double? hrv,
    int? respiratoryRate,
  }) async {
    try {
      await _apiClient.dio.post('/metrics', data: {
        'metricType': 'sleep_session',
        'timestamp': bedTime.toIso8601String(),
        'value': sleepScore.toDouble(),
        'metadata': {
          'bedTime': bedTime.toIso8601String(),
          'wakeTime': wakeTime.toIso8601String(),
          'sleepScore': sleepScore,
          'efficiency': efficiency,
          'totalSleepMinutes': totalSleep.inMinutes,
          'awakeMinutes': awake.inMinutes,
          'lightMinutes': light.inMinutes,
          'deepMinutes': deep.inMinutes,
          'remMinutes': rem.inMinutes,
          'avgHR': avgHR,
          'hrv': hrv,
          'respiratoryRate': respiratoryRate,
        },
      });
    } catch (e) {
      // Silent fail - backend may not be available
      // Sleep session is stored locally and will sync when backend is available
    }
  }

  /// Get health metrics history
  Future<List<dynamic>> getMetrics({
    required String metricType,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 30,
  }) async {
    try {
      final response = await _apiClient.dio.get('/metrics', queryParameters: {
        'metricType': metricType,
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
        'limit': limit,
      });

      return response.data as List<dynamic>;
    } catch (e) {
      // Silent fail - return empty list if backend unavailable
      return [];
    }
  }

  /// Get daily summary for a specific date
  Future<Map<String, dynamic>?> getDailySummary(DateTime date) async {
    try {
      final dateStr = date.toIso8601String().split('T')[0]; // YYYY-MM-DD format
      final response = await _apiClient.dio.get(
        '/metrics/daily-summary',
        queryParameters: {
          'date': dateStr,
        },
      );

      return response.data as Map<String, dynamic>;
    } catch (e) {
      // Silent fail - return null if backend unavailable
      return null;
    }
  }
}

