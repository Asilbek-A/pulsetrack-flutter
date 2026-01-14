import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

/// GPS Location Tracking Service
/// Real-time location tracking, distance calculation, speed, and route recording
class GpsLocationService {
  static final GpsLocationService _instance = GpsLocationService._internal();
  factory GpsLocationService() => _instance;
  GpsLocationService._internal();
  
  // Mock tracking for web
  Timer? _mockTrackingTimer;

  // Streams
  final _locationController = StreamController<Position>.broadcast();
  final _distanceController = StreamController<double>.broadcast();
  final _speedController = StreamController<double>.broadcast();

  // State
  bool _isTracking = false;
  Position? _lastPosition;
  double _totalDistance = 0; // meters
  double _currentSpeed = 0; // km/h
  final List<Position> _routePoints = [];
  DateTime? _trackingStartTime;
  
  StreamSubscription<Position>? _positionSubscription;

  // Getters
  Stream<Position> get locationStream => _locationController.stream;
  Stream<double> get distanceStream => _distanceController.stream;
  Stream<double> get speedStream => _speedController.stream;
  
  bool get isTracking => _isTracking;
  double get totalDistance => _totalDistance;
  double get currentSpeed => _currentSpeed;
  Position? get currentPosition => _lastPosition;
  List<Position> get routePoints => List.unmodifiable(_routePoints);
  Duration get trackingDuration => _trackingStartTime != null 
      ? DateTime.now().difference(_trackingStartTime!)
      : Duration.zero;

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Check location permission
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Request location permission
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  /// Get current location (one-time)
  Future<Position?> getCurrentLocation() async {
    try {
      // Web: Return mock location
      if (kIsWeb) {
        return Position(
          latitude: 41.2995,
          longitude: 69.2401,
          timestamp: DateTime.now(),
          accuracy: 10,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        );
      }

      // Mobile: Check permission
      LocationPermission permission = await checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      // Check if location service is enabled
      bool serviceEnabled = await isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      // Get position
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print('Error getting current location: $e');
      return null;
    }
  }

  /// Start tracking location
  Future<bool> startTracking() async {
    if (_isTracking) return true;

    try {
      // Reset tracking data
      _totalDistance = 0;
      _currentSpeed = 0;
      _routePoints.clear();
      _lastPosition = null;
      _trackingStartTime = DateTime.now();

      // Web platform: Use mock tracking
      if (kIsWeb) {
        _isTracking = true;
        _startMockTracking();
        return true;
      }

      // Mobile: Check permission and service
      final permission = await checkPermission();
      if (permission == LocationPermission.denied || 
          permission == LocationPermission.deniedForever) {
        return false;
      }

      final serviceEnabled = await isLocationServiceEnabled();
      if (!serviceEnabled) {
        return false;
      }

      // Start listening to position updates
      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // Update every 5 meters
      );

      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        _onLocationUpdate,
        onError: (error) {
          print('Location stream error: $error');
        },
      );

      _isTracking = true;
      return true;
    } catch (e) {
      print('Error starting tracking: $e');
      return false;
    }
  }

  /// Stop tracking location
  Future<void> stopTracking() async {
    if (!_isTracking) return;

    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _mockTrackingTimer?.cancel();
    _mockTrackingTimer = null;
    _isTracking = false;
    _trackingStartTime = null;
  }

  /// Start mock tracking for web testing
  void _startMockTracking() {
    // Starting point: Tashkent (example)
    double lat = 41.2995;
    double lng = 69.2401;
    int pointIndex = 0;

    _mockTrackingTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      // Simulate movement
      lat += (math.Random().nextDouble() - 0.5) * 0.0002; // ~20m random movement
      lng += (math.Random().nextDouble() - 0.5) * 0.0002;
      
      final mockPosition = Position(
        latitude: lat,
        longitude: lng,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 0,
        heading: 0,
        speed: 2.5, // ~9 km/h
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      );

      _onLocationUpdate(mockPosition);
      pointIndex++;

      // Stop after 50 points (100 seconds)
      if (pointIndex >= 50) {
        timer.cancel();
      }
    });
  }

  /// Handle location update
  void _onLocationUpdate(Position position) {
    // Add to route
    _routePoints.add(position);

    // Calculate distance from last position
    if (_lastPosition != null) {
      final distance = calculateDistance(
        _lastPosition!.latitude,
        _lastPosition!.longitude,
        position.latitude,
        position.longitude,
      );
      
      _totalDistance += distance;
      _distanceController.add(_totalDistance);

      // Calculate speed (km/h)
      final timeDiff = position.timestamp.difference(_lastPosition!.timestamp).inSeconds;
      if (timeDiff > 0) {
        _currentSpeed = (distance / timeDiff) * 3.6; // m/s to km/h
        _speedController.add(_currentSpeed);
      }
    }

    _lastPosition = position;
    _locationController.add(position);
  }

  /// Calculate distance between two coordinates using Haversine formula
  /// Returns distance in meters
  double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadius = 6371000.0; // meters

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  double _toRadians(double degree) {
    return degree * math.pi / 180;
  }

  /// Calculate average speed (km/h)
  double getAverageSpeed() {
    if (_trackingStartTime == null) return 0;
    
    final duration = DateTime.now().difference(_trackingStartTime!);
    if (duration.inSeconds == 0) return 0;
    
    // km/h
    return (_totalDistance / duration.inSeconds) * 3.6;
  }

  /// Calculate pace (min/km)
  double getPace() {
    final avgSpeed = getAverageSpeed();
    if (avgSpeed == 0) return 0;
    
    return 60 / avgSpeed; // min/km
  }

  /// Get elevation gain (if available)
  double getElevationGain() {
    if (_routePoints.length < 2) return 0;
    
    double gain = 0;
    for (int i = 1; i < _routePoints.length; i++) {
      final prevAlt = _routePoints[i - 1].altitude;
      final currAlt = _routePoints[i].altitude;
      
      if (currAlt > prevAlt) {
        gain += currAlt - prevAlt;
      }
    }
    
    return gain;
  }

  /// Get elevation loss (if available)
  double getElevationLoss() {
    if (_routePoints.length < 2) return 0;
    
    double loss = 0;
    for (int i = 1; i < _routePoints.length; i++) {
      final prevAlt = _routePoints[i - 1].altitude;
      final currAlt = _routePoints[i].altitude;
      
      if (currAlt < prevAlt) {
        loss += prevAlt - currAlt;
      }
    }
    
    return loss;
  }

  /// Reset all tracking data
  void reset() {
    _totalDistance = 0;
    _currentSpeed = 0;
    _routePoints.clear();
    _lastPosition = null;
    _trackingStartTime = null;
  }

  /// Format distance for display
  String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.toStringAsFixed(0)} m';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  /// Format speed for display
  String formatSpeed(double kmh) {
    return '${kmh.toStringAsFixed(1)} km/h';
  }

  /// Format pace for display
  String formatPace(double minPerKm) {
    final minutes = minPerKm.floor();
    final seconds = ((minPerKm - minutes) * 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')} min/km';
  }

  /// Format duration for display
  String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '${hours}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Export route as GPX (for external apps)
  String exportRouteAsGPX() {
    if (_routePoints.isEmpty) return '';

    final buffer = StringBuffer();
    buffer.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    buffer.writeln('<gpx version="1.1" creator="PulseTrack">');
    buffer.writeln('  <trk>');
    buffer.writeln('    <name>Route</name>');
    buffer.writeln('    <trkseg>');

    for (final point in _routePoints) {
      buffer.writeln('      <trkpt lat="${point.latitude}" lon="${point.longitude}">');
      buffer.writeln('        <ele>${point.altitude}</ele>');
      buffer.writeln('        <time>${point.timestamp.toIso8601String()}</time>');
      buffer.writeln('      </trkpt>');
    }

    buffer.writeln('    </trkseg>');
    buffer.writeln('  </trk>');
    buffer.writeln('</gpx>');

    return buffer.toString();
  }

  /// Dispose
  void dispose() {
    _positionSubscription?.cancel();
    _locationController.close();
    _distanceController.close();
    _speedController.close();
  }
}

