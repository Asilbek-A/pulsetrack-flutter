import '../api_client.dart';

class HealthMetricsService {
  final ApiClient _apiClient = ApiClient.instance;

  /// Save health metrics batch to backend
  /// Backend endpoint: POST /metrics/health/batch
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
    // Only save if we have real data (heartRate > 0)
    if (heartRate <= 0) return;
    
    try {
      await _apiClient.dio.post('/metrics/health/batch', data: {
        'items': [
          {
            'timestamp': DateTime.now().toIso8601String(),
            'restingHR': heartRate,
            'hrv': hrv,
            'respRate': respiratoryRate,
            'skinTempDiff': temperature,
          },
        ],
      });
      print('✅ Metrics saved to backend');
    } catch (e) {
      print('⚠️ Metrics save failed (backend may not be available): $e');
    }
  }

  /// Save daily summary — uses the same health/batch endpoint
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
    // Only save if we have real metrics data
    if (recoveryScore <= 0 && strainScore <= 0 && steps <= 0) return;
    
    try {
      await _apiClient.dio.post('/metrics/health/batch', data: {
        'items': [
          {
            'timestamp': DateTime.now().toIso8601String(),
            'restingHR': avgHR?.toInt(),
            'hrv': avgHRV,
            'respRate': null,
            'skinTempDiff': avgTemperature,
          },
        ],
      });
      print('✅ Daily summary saved to backend');
    } catch (e) {
      print('⚠️ Daily summary save failed: $e');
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
      await _apiClient.dio.post('/metrics/health/batch', data: {
        'items': [
          {
            'timestamp': bedTime.toIso8601String(),
            'restingHR': avgHR,
            'hrv': hrv,
            'respRate': respiratoryRate?.toDouble(),
            'skinTempDiff': null,
          },
        ],
      });
      print('✅ Sleep session saved to backend');
    } catch (e) {
      print('⚠️ Sleep session save failed: $e');
    }
  }

  /// Get health metrics history from backend
  /// Backend endpoint: GET /metrics/health
  Future<List<dynamic>> getMetrics({
    required String metricType,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 30,
  }) async {
    try {
      final response = await _apiClient.dio.get('/metrics/health', queryParameters: {
        if (startDate != null) 'from': startDate.toIso8601String(),
        if (endDate != null) 'to': endDate.toIso8601String(),
      });

      return response.data as List<dynamic>? ?? [];
    } catch (e) {
      print('⚠️ Metrics fetch failed: $e');
      return [];
    }
  }

  /// Get daily summary for a specific date
  /// Backend endpoint: GET /metrics/daily-summary
  Future<Map<String, dynamic>?> getDailySummary(DateTime date) async {
    try {
      final dateStr = date.toIso8601String().split('T')[0];
      final response = await _apiClient.dio.get(
        '/metrics/daily-summary',
        queryParameters: {'date': dateStr},
      );

      return response.data as Map<String, dynamic>;
    } catch (e) {
      print('⚠️ Daily summary fetch failed: $e');
      return null;
    }
  }
}

