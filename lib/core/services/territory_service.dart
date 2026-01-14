import 'package:geolocator/geolocator.dart';
import '../api_client.dart';

class TerritoryService {
  final ApiClient _apiClient = ApiClient.instance;

  /// Save workout route and capture territories
  Future<Map<String, dynamic>> saveWorkoutRoute({
    required String workoutType,
    required double distance,
    required int durationSeconds,
    required double avgSpeed,
    required List<Position> route,
    required int color,
    required String colorName,
  }) async {
    try {
      // Convert route to JSON
      final routeJson = route.map((pos) => {
        'lat': pos.latitude,
        'lng': pos.longitude,
        'timestamp': pos.timestamp?.toIso8601String() ?? DateTime.now().toIso8601String(),
      }).toList();

      final response = await _apiClient.dio.post(
        '/territories/workout',
        data: {
          'workoutType': workoutType,
          'distance': distance,
          'durationSeconds': durationSeconds,
          'avgSpeed': avgSpeed,
          'route': routeJson,
          'color': color,
          'colorName': colorName,
        },
      );

      return response.data as Map<String, dynamic>;
    } catch (e) {
      print('Error saving workout route: $e');
      rethrow;
    }
  }

  /// Get territories in a bounding box
  Future<List<dynamic>> getTerritoriesInBounds({
    required double minLat,
    required double maxLat,
    required double minLng,
    required double maxLng,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/territories/map',
        queryParameters: {
          'minLat': minLat,
          'maxLat': maxLat,
          'minLng': minLng,
          'maxLng': maxLng,
        },
      );

      return response.data as List<dynamic>;
    } catch (e) {
      print('Error getting territories: $e');
      return [];
    }
  }

  /// Get user's territories
  Future<Map<String, dynamic>> getMyTerritories() async {
    try {
      final response = await _apiClient.dio.get('/territories/my');
      return response.data as Map<String, dynamic>;
    } catch (e) {
      print('Error getting my territories: $e');
      rethrow;
    }
  }

  /// Get workout routes
  Future<List<dynamic>> getWorkoutRoutes({int limit = 10}) async {
    try {
      final response = await _apiClient.dio.get(
        '/territories/workouts',
        queryParameters: {'limit': limit},
      );

      return response.data as List<dynamic>;
    } catch (e) {
      print('Error getting workout routes: $e');
      return [];
    }
  }

  /// Get leaderboard
  Future<List<dynamic>> getLeaderboard() async {
    try {
      final response = await _apiClient.dio.get('/territories/leaderboard');
      return response.data as List<dynamic>;
    } catch (e) {
      print('Error getting leaderboard: $e');
      return [];
    }
  }
}

