import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:geolocator/geolocator.dart' hide ActivityType;
import '../models/health_data.dart';
import '../models/device_capabilities.dart';
import '../models/age_models.dart';
import '../services/ble_health_service.dart';
import '../services/health_algorithm_service.dart';
import '../services/gps_location_service.dart';
import '../services/health_metrics_service.dart';
import '../services/age_calculation_service.dart';

/// Comprehensive Health Data Provider
/// Manages all health data state and provides real-time updates to UI
class HealthDataProvider extends ChangeNotifier {
  static final HealthDataProvider _instance = HealthDataProvider._internal();
  factory HealthDataProvider() => _instance;
  HealthDataProvider._internal() {
    _initialize();
  }

  final BleHealthService _bleService = BleHealthService();
  final HealthAlgorithmService _algorithmService = HealthAlgorithmService();
  final GpsLocationService _gpsService = GpsLocationService();
  final HealthMetricsService _metricsService = HealthMetricsService();

  // Subscriptions
  final List<StreamSubscription> _subscriptions = [];
  Timer? _metricsTimer;

  // Connection State
  bool _isConnected = false;
  bool _isScanning = false;
  String? _connectedDeviceName;
  DeviceType _deviceType = DeviceType.unknown;
  int? _batteryLevel;

  // Real-time Vitals
  int _currentHR = 0;
  double? _currentHRV;
  int? _currentSpO2;
  double? _currentTemperature;
  double? _currentRespiratoryRate;
  int _currentStress = 0; // 0 = no data, not default 50

  // Daily Metrics
  int _recoveryScore = 0;
  double _strainScore = 0.0;
  int _sleepScore = 0;
  int _todaySteps = 0;
  double _todayDistance = 0;
  double _todayCalories = 0;
  double _todayActiveCalories = 0;
  int _todayActiveMinutes = 0;
  int _todayFloors = 0;
  
  // Track whether we have real data (not defaults)
  bool _hasRealHRV = false;  // true when 20+ real RR intervals received
  bool _hasRealSleep = false; // true when at least one sleep session analyzed
  bool _userProfileLoaded = false; // true when profile loaded from backend
  
  // GPS Tracking
  bool _isGpsTracking = false;
  Position? _currentLocation;
  double _gpsDistance = 0;
  double _gpsSpeed = 0;
  double _gpsElevation = 0;
  DateTime? _gpsTrackingStartTime;
  int _gpsTrackingBaseActiveMinutes = 0;
  double _gpsTrackingBaseCalories = 0;
  double _gpsStrain = 0.0; // Track GPS strain separately to avoid double counting

  // Activity
  ActivityType _currentActivity = ActivityType.stationary;
  Duration _activityDuration = Duration.zero;

  // History
  final List<HeartRateReading> _hrHistory = [];
  final List<SpO2Reading> _spo2History = [];
  final List<TemperatureReading> _tempHistory = [];
  final List<ScanResult> _scanResults = [];
  
  // Sleep
  SleepAnalysis? _lastSleepAnalysis;
  SleepSession? _lastSleepSession;
  final List<SleepSession> _sleepHistory = [];
  
  // Daily Summary
  DailySummary? _lastDailySummary;
  final List<DailySummary> _dailyHistory = [];
  
  // User Profilee
  UserHealthProfilee _userProfilee = UserHealthProfilee.defaultProfilee();

  // Age calculation
  BiologicalAge? _biologicalAge;

  // ============== GETTERS ==============
  
  // Connection
  bool get isConnected => _isConnected;
  bool get isScanning => _isScanning;
  String? get connectedDeviceName => _connectedDeviceName;
  DeviceType get deviceType => _deviceType;
  int? get batteryLevel => _batteryLevel;
  DeviceCapabilities get capabilities => _bleService.capabilities;

  // Real-time Vitals
  int get currentHR => _currentHR;
  double? get currentHRV => _currentHRV;
  int? get currentSpO2 => _currentSpO2;
  double? get currentTemperature => _currentTemperature;
  double? get currentRespiratoryRate => _currentRespiratoryRate;
  int get currentStressLevel => _currentStress;

  // Daily Metrics
  int get recoveryScore => _recoveryScore;
  double get strainScore => _strainScore;
  int get sleepScore => _sleepScore;
  int get todaySteps => _todaySteps;
  double get todayDistance => _todayDistance;
  double get todayCalories => _todayCalories;
  double get todayActiveCalories => _todayActiveCalories;
  int get todayActiveMinutes => _todayActiveMinutes;
  int get todayFloors => _todayFloors;

  // Activity
  ActivityType get currentActivity => _currentActivity;
  Duration get activityDuration => _activityDuration;
  
  // GPS Tracking
  bool get isGpsTracking => _isGpsTracking;
  Position? get currentLocation => _currentLocation;
  double get gpsDistance => _gpsDistance;
  double get gpsSpeed => _gpsSpeed;
  double get gpsElevation => _gpsElevation;
  GpsLocationService get gpsService => _gpsService;

  // History
  List<HeartRateReading> get hrHistory => List.unmodifiable(_hrHistory);
  List<SpO2Reading> get spo2History => List.unmodifiable(_spo2History);
  List<TemperatureReading> get tempHistory => List.unmodifiable(_tempHistory);
  List<ScanResult> get scanResults => List.unmodifiable(_scanResults);

  // Sleep
  SleepAnalysis? get lastSleepAnalysis => _lastSleepAnalysis;
  SleepSession? get lastSleepSession => _lastSleepSession;
  List<SleepSession> get weeklySleepSessions {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final sessions = _sleepHistory.where((s) => s.bedTime.isAfter(weekAgo)).toList();
    sessions.sort((a, b) => b.bedTime.compareTo(a.bedTime));
    return sessions;
  }

  /// Last 33 days of sleep sessions (for biological age calculation)
  List<SleepSession> get monthlySleepSessions {
    final now = DateTime.now();
    final monthAgo = now.subtract(const Duration(days: 33));
    final sessions = _sleepHistory.where((s) => s.bedTime.isAfter(monthAgo)).toList();
    sessions.sort((a, b) => b.bedTime.compareTo(a.bedTime));
    return sessions;
  }
  
  // Daily Summary
  DailySummary? get lastDailySummary => _lastDailySummary;
  List<DailySummary> get dailyHistory => List.unmodifiable(_dailyHistory);
  
  // Stress (returning as StressReading for compatibility)
  StressReading? get currentStress => StressReading(
    level: _currentStress,
    timestamp: DateTime.now(),
    hrv: _currentHRV,
    heartRate: _currentHR > 0 ? _currentHR : null,
  );

  // User Profilee
  UserHealthProfilee get userProfilee => _userProfilee;

  // Age
  BiologicalAge? get biologicalAge => _biologicalAge;

  /// Minimum required days for biological age calculation (like WHOOP: 33 days)
  static const int minDaysForAge = 33;

  /// Total collected days count (used for all metrics).
  /// Uyqu tarixidan + kunlik tarixdan hisoblanadi.
  int get daysOfData {
    final now = DateTime.now();
    // 90 kunlik oyna (yetarlicha katta)
    final cutoff = now.subtract(const Duration(days: 90));
    final sleepDays = _sleepHistory
        .where((s) => s.bedTime.isAfter(cutoff))
        .map((s) => DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day))
        .toSet()
        .length;
    final dailyDays = _dailyHistory.length;
    final hasLiveData = _isConnected && _currentHRV != null && _currentHRV! > 0;
    final liveDay = hasLiveData ? 1 : 0;
    return math.max(sleepDays, dailyDays) + liveDay;
  }

  // ── Metrika unlock holati getters ─────────────────────────────────────────
  bool get isRecoveryUnlocked => daysOfData >= 3;
  bool get isStrainUnlocked => daysOfData >= 3;
  bool get isHRVUnlocked => daysOfData >= 3;
  bool get isRespiratoryUnlocked => daysOfData >= 3;
  bool get isSleepCoachUnlocked => daysOfData >= 14;
  bool get isSpO2Unlocked => daysOfData >= 30;
  bool get isTemperatureUnlocked => daysOfData >= 30;
  bool get isHealthMonitorUnlocked => daysOfData >= 30;
  // Uses existing hasEnoughDataForAge for biological age

  /// How many real sensor days are available (0..minDaysForAge)
  int get ageDataDaysCollected {
    // Count unique days from sleep history (last 33 days)
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 33));
    final sleepDays = _sleepHistory
        .where((s) => s.bedTime.isAfter(cutoff))
        .map((s) => DateTime(s.bedTime.year, s.bedTime.month, s.bedTime.day))
        .toSet()
        .length;
    final dailyDays = _dailyHistory.length;
    // Also count current day if we have live HR data from device
    final hasLiveData = _isConnected && _currentHRV != null && _currentHRV! > 0;
    final liveDay = hasLiveData ? 1 : 0;
    return math.min((math.max(sleepDays, dailyDays) + liveDay), minDaysForAge);
  }

  /// True only when enough data is collected for a meaningful age estimate
  bool get hasEnoughDataForAge => ageDataDaysCollected >= minDaysForAge;

  /// Calculate biological age using full 33-day averaged data (WHOOP-style)
  Future<void> calculateBiologicalAge() async {
    final ageService = AgeCalculationService();
    final sleepSessions = monthlySleepSessions; // 33 kunlik uyqu sessiyalari

    // ── 33-day averages (from dailyHistory) ──────────────────────────
    // Faqat WHOOP faktorlari: HRV, RHR, Recovery, Sleep, Strain, SpO2, RespRate
    final history = _dailyHistory;

    double? avgHRV;
    int? avgRestingHR;
    int? avgRecoveryScore;
    double? avgSleepScore;
    double? avgStrainScore;
    double? avgSpO2;
    double? avgRespiratoryRate;

    if (history.isNotEmpty) {
      // HRV
      final hrvValues = history
          .where((d) => d.avgHRV > 0)
          .map((d) => d.avgHRV)
          .toList();
      if (hrvValues.isNotEmpty) {
        avgHRV = hrvValues.reduce((a, b) => a + b) / hrvValues.length;
      }

      // Resting HR
      final rhrValues = history
          .where((d) => d.restingHR > 0)
          .map((d) => d.restingHR.toDouble())
          .toList();
      if (rhrValues.isNotEmpty) {
        avgRestingHR =
            (rhrValues.reduce((a, b) => a + b) / rhrValues.length).round();
      }

      // Recovery score
      final recoveryValues = history
          .where((d) => d.recoveryScore > 0)
          .map((d) => d.recoveryScore.toDouble())
          .toList();
      if (recoveryValues.isNotEmpty) {
        avgRecoveryScore =
            (recoveryValues.reduce((a, b) => a + b) / recoveryValues.length)
                .round();
      }

      // Sleep score
      final sleepValues = history
          .where((d) => d.sleepScore != null && d.sleepScore! > 0)
          .map((d) => d.sleepScore!.toDouble())
          .toList();
      if (sleepValues.isNotEmpty) {
        avgSleepScore = sleepValues.reduce((a, b) => a + b) / sleepValues.length;
      }

      // Strain score
      final strainValues = history
          .where((d) => d.strainScore > 0)
          .map((d) => d.strainScore)
          .toList();
      if (strainValues.isNotEmpty) {
        avgStrainScore =
            strainValues.reduce((a, b) => a + b) / strainValues.length;
      }

      // SpO2
      final spo2Values = history
          .where((d) => d.avgSpO2 != null && d.avgSpO2! > 0)
          .map((d) => d.avgSpO2!)
          .toList();
      if (spo2Values.isNotEmpty) {
        avgSpO2 = spo2Values.reduce((a, b) => a + b) / spo2Values.length;
      }

      // Respiratory Rate (uyqudagi)
      final respValues = history
          .where((d) => d.avgRespiratoryRate != null && d.avgRespiratoryRate! > 0)
          .map((d) => d.avgRespiratoryRate!)
          .toList();
      if (respValues.isNotEmpty) {
        avgRespiratoryRate =
            respValues.reduce((a, b) => a + b) / respValues.length;
      }
    }

    // If dailyHistory is empty — fallback to current session
    avgHRV ??= _currentHRV;
    avgRestingHR ??= _userProfilee.restingHR > 0 ? _userProfilee.restingHR : null;
    avgRecoveryScore ??= _recoveryScore > 0 ? _recoveryScore : null;
    avgSleepScore ??= _sleepScore > 0 ? _sleepScore.toDouble() : null;
    avgStrainScore ??= _strainScore > 0 ? _strainScore : null;

    final effRestingHR = avgRestingHR ?? _userProfilee.restingHR;

    _biologicalAge = ageService.calculateBiologicalAge(
      chronologicalAge: _userProfilee.age,
      currentHRV: avgHRV,
      restingHR: effRestingHR,
      recoveryScore: avgRecoveryScore,
      sleepScore: avgSleepScore,
      strainScore: avgStrainScore,
      avgHRV: avgHRV,
      avgRestingHR: avgRestingHR,
      recentSleepSessions: sleepSessions.isNotEmpty ? sleepSessions : null,
      avgSpO2: avgSpO2,
      avgRespiratoryRate: avgRespiratoryRate,
      daysOfData: math.max(history.length, sleepSessions.length),
    );

    notifyListeners();
  }

  /// Normalized HRV score (0–100) similar to WHOOP style display
  /// - Uses user's baselineHRV as reference
  /// - ~50 = around baseline, >50 = better than baseline, <50 = worse
  double get hrvScore {
    final current = _currentHRV;
    if (current == null || current <= 0) return 0;

    final baseline = _userProfilee.baselineHRV;
    if (baseline <= 0) {
      // Fallback: clamp raw ms to 0–100 if baseline not set
      return current.clamp(0.0, 100.0);
    }

    final ratio = current / baseline;
    final score = (ratio * 50.0).clamp(0.0, 100.0);
    return score;
  }

  /// Convert a given HRV value in ms into a 0–100 score using the same method
  double hrvScoreFromMs(double? hrvMs) {
    if (hrvMs == null || hrvMs <= 0) return 0;
    final baseline = _userProfilee.baselineHRV;
    if (baseline <= 0) {
      return hrvMs.clamp(0.0, 100.0);
    }
    final ratio = hrvMs / baseline;
    return (ratio * 50.0).clamp(0.0, 100.0);
  }

  /// Load historical daily summaries from backend (last [days] days, default 33)
  Future<void> loadDailyHistory({int days = 33}) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(Duration(days: days - 1));
      final raw = await _metricsService.getMetrics(
        metricType: 'daily_summary',
        startDate: start,
        endDate: now,
        limit: days,
      );

      _dailyHistory
        ..clear()
        ..addAll(raw.map((item) {
          // Expecting generic metric record shape from backend:
          // { metricType, timestamp, value, metadata: { ... } }
          try {
            final map = item as Map<String, dynamic>;
            final meta = (map['metadata'] ?? {}) as Map<String, dynamic>;
            final ts = DateTime.parse(map['timestamp'] as String);
            final dateOnly = DateTime(ts.year, ts.month, ts.day);

            return DailySummary(
              date: dateOnly,
              recoveryScore: (meta['recoveryScore'] ?? map['value'] ?? 0).toInt(),
              strainScore: (meta['strainScore'] ?? 0.0).toDouble(),
              sleepScore: (meta['sleepScore'] as num?)?.toInt(),
              avgHR: (meta['avgHR'] ?? 0).toInt(),
              restingHR: _userProfilee.restingHR,
              maxHR: _userProfilee.maxHR,
              avgHRV: (meta['avgHRV'] ?? 0.0).toDouble(), // No fake baseline
              steps: (meta['steps'] ?? 0).toInt(),
              distance: (meta['distance'] ?? 0.0).toDouble(),
              calories: (meta['calories'] ?? 0.0).toDouble(),
              activeCalories: (meta['activeCalories'] ?? 0.0).toDouble(),
              activeMinutes: (meta['activeMinutes'] ?? 0).toInt(),
              floors: (meta['floors'] ?? 0).toInt(),
              avgSpO2: (meta['avgSpO2'] as num?)?.toDouble(),
              avgTemperature: (meta['avgTemperature'] as num?)?.toDouble(),
              avgRespiratoryRate: (meta['avgRespiratoryRate'] as num?)?.toDouble(),
              avgStress: (meta['avgStress'] as num?)?.toInt(),
            );
          } catch (_) {
            // Fallback to empty summary if parsing fails
            return DailySummary.empty(DateTime.now());
          }
        }));

      // Sort by date ascending
      _dailyHistory.sort((a, b) => a.date.compareTo(b.date));
      notifyListeners();
    } catch (_) {
      // If backend unavailable, keep existing history (or empty) silently
    }
  }

  // ============== INITIALIZATION ==============
  
  void _initialize() {
    _algorithmService.initialize();
    
    // Setup sleep detection callback to automatically analyze sleep
    _algorithmService.onSleepSessionComplete = (bedTime, wakeTime) {
      analyzeSleep(bedTime: bedTime, wakeTime: wakeTime);
    };
    
    // Only real device data will be used - no mock data
    
    // Start periodic metrics sync to backend (every 5 minutes)
    _metricsTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _syncMetricsToBackend();
    });
    
    // Sync immediately on app start (after 10 seconds)
    Future.delayed(const Duration(seconds: 10), () {
      _syncMetricsToBackend();
    });
    
    // Heart Rate Stream
    _subscriptions.add(_bleService.heartRateStream.listen((reading) {
      _currentHR = reading.bpm;
      _hrHistory.add(reading);
      if (_hrHistory.length > 2000) {
        _hrHistory.removeAt(0);
      }
      _updateCalculations();
      notifyListeners();
    }));
    
    // Connection Stream
    _subscriptions.add(_bleService.connectionStream.listen((connected) {
      _isConnected = connected;
      _connectedDeviceName = _bleService.connectedDeviceName;
      _deviceType = _bleService.deviceType;
      notifyListeners();
    }));
    
    // Battery Stream
    _subscriptions.add(_bleService.batteryStream.listen((level) {
      _batteryLevel = level;
      notifyListeners();
    }));

    // SpO2 Stream
    _subscriptions.add(_bleService.spo2Stream.listen((reading) {
      _currentSpO2 = reading.percentage;
      _spo2History.add(reading);
      if (_spo2History.length > 500) {
        _spo2History.removeAt(0);
      }
      notifyListeners();
    }));

    // Temperature Stream
    _subscriptions.add(_bleService.temperatureStream.listen((reading) {
      _currentTemperature = reading.celsius;
      _tempHistory.add(reading);
      if (_tempHistory.length > 500) {
        _tempHistory.removeAt(0);
      }
      notifyListeners();
    }));

    // Steps Stream
    _subscriptions.add(_bleService.stepsStream.listen((reading) {
      _todaySteps = reading.steps;
      _todayDistance = reading.distance;
      notifyListeners();
    }));

    // Respiratory Stream
    _subscriptions.add(_bleService.respiratoryStream.listen((reading) {
      _currentRespiratoryRate = reading.breathsPerMinute;
      notifyListeners();
    }));

    // Activity Stream
    _subscriptions.add(_bleService.activityStream.listen((reading) {
      _currentActivity = reading.type;
      _todayActiveMinutes = reading.activeMinutes;
      _todayActiveCalories = reading.calories;
      notifyListeners();
    }));
    
    // GPS Location Stream
    _subscriptions.add(_gpsService.locationStream.listen((position) {
      _currentLocation = position;
      notifyListeners();
    }));
    
    // GPS Distance Stream
    _subscriptions.add(_gpsService.distanceStream.listen((distance) {
      _gpsDistance = distance;
      _todayDistance = distance; // Update total distance
      
      // Update calories and active minutes during GPS tracking
      if (_isGpsTracking) {
        _updateGpsActivityMetrics();
      }
      
      notifyListeners();
    }));
    
    // GPS Speed Stream
    _subscriptions.add(_gpsService.speedStream.listen((speed) {
      _gpsSpeed = speed;
      
      // Update calculations when speed changes during GPS tracking
      if (_isGpsTracking) {
        _updateGpsActivityMetrics();
        _updateCalculations();
      }
      
      notifyListeners();
    }));
  }

  void _updateCalculations() {
    // ── HRV: only from REAL bracelet RR intervals ──
    var hrv = _bleService.calculateHRV();
    if (hrv != null && hrv.rmssd > 0) {
      _currentHRV = hrv.rmssd;
      _hasRealHRV = true;
    }
    // If no real HRV yet, keep _currentHRV as null (don't show fake data)
    
    // ── Recovery: ONLY calculate when we have real HRV data ──
    // WHOOP: Recovery is only shown after first sleep session
    if (_hasRealHRV) {
      _recoveryScore = _algorithmService.calculateRecoveryScore(
        lastNightSleep: _lastSleepSession,
      );
    }
    // Otherwise recovery stays at 0 — no fake data
    
    // ── Strain: already returns 0 when no TRIMP accumulated ──
    _strainScore = _algorithmService.calculateStrainScore();
    
    // ── Stress: only calculate when we have real HR data ──
    if (_currentHR > 0) {
      _currentStress = _algorithmService.calculateStressLevel();
    }
    
    // ── Activity ──
    _currentActivity = _algorithmService.currentActivity;
    _activityDuration = _algorithmService.getActivityDuration();
    
    // ── Calories: only active calories from HR, BMR only with real profile ──
    var calories = _algorithmService.calculateDailyCalories(
      includeBMR: _userProfileLoaded,
    );
    _todayActiveCalories = calories.activeCalories;
    _todayCalories = calories.totalCalories;
    
    // ── Steps from BLE service ──
    _todaySteps = _bleService.todaySteps;
    _todayDistance = _bleService.todayDistance;
    _todayActiveMinutes = _algorithmService.todayActiveMinutes;

    // Calculate biological age periodically (once per hour)
    final now = DateTime.now();
    if (now.minute == 0 && now.second < 5) {
      calculateBiologicalAge();
    }
  }

  // ============== DEVICE OPERATIONS ==============

  /// Start scanning for BLE devices
  Future<void> startScan() async {
    _isScanning = true;
    _scanResults.clear();
    notifyListeners();

    try {
      var results = await _bleService.scanDevices();
      _scanResults.addAll(results);
    } catch (e) {
      print('Scan error: $e');
    }
    
    _isScanning = false;
    notifyListeners();
  }

  /// Stop scanning
  Future<void> stopScan() async {
    await _bleService.stopScan();
    _isScanning = false;
    notifyListeners();
  }

  /// Connect to a device
  Future<bool> connectToDevice(BluetoothDevice device) async {
    bool success = await _bleService.connectToDevice(device);
    if (success) {
      _isConnected = true;
      _connectedDeviceName = device.platformName;
      _deviceType = _bleService.deviceType;
      notifyListeners();
    }
    return success;
  }

  /// Disconnect from device
  Future<void> disconnect() async {
    await _bleService.disconnect();
    _isConnected = false;
    _connectedDeviceName = null;
    _deviceType = DeviceType.unknown;
    _currentHR = 0;
    _currentHRV = null;
    _currentSpO2 = null;
    _currentTemperature = null;
    _currentRespiratoryRate = null;
    _batteryLevel = null;
    notifyListeners();
  }

  // ============== SLEEP OPERATIONS ==============

  /// Analyze sleep data
  void analyzeSleep({
    required DateTime bedTime,
    required DateTime wakeTime,
  }) {
    _lastSleepAnalysis = _algorithmService.analyzeSleep(
      bedTime: bedTime,
      wakeTime: wakeTime,
    );
    
    _sleepScore = _lastSleepAnalysis!.performance;
    
    // Create sleep session
    _lastSleepSession = SleepSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      bedTime: bedTime,
      wakeTime: wakeTime,
      totalDuration: wakeTime.difference(bedTime),
      awakeDuration: _lastSleepAnalysis!.awakeDuration,
      lightDuration: _lastSleepAnalysis!.lightDuration,
      deepDuration: _lastSleepAnalysis!.deepDuration,
      remDuration: _lastSleepAnalysis!.remDuration,
      sleepScore: _sleepScore,
      efficiency: _lastSleepAnalysis!.efficiency,
      wakeEvents: _lastSleepAnalysis!.wakeEvents,
      stages: _lastSleepAnalysis!.stages,
    );
    
    // Add to sleep history
    _sleepHistory.add(_lastSleepSession!);
    if (_sleepHistory.length > 60) { // Keep last 60 days (enough for age calc)
      _sleepHistory.removeAt(0);
    }
    
    // Update recovery after sleep
    _recoveryScore = _algorithmService.calculateRecoveryScore(
      lastNightSleep: _lastSleepSession,
    );
    
    // Update daily summary
    _updateDailySummary();
    
    notifyListeners();
  }
  
  /// Update daily summary
  void _updateDailySummary() {
    _lastDailySummary = DailySummary(
      date: DateTime.now(),
      recoveryScore: _recoveryScore,
      strainScore: _strainScore,
      sleepScore: _sleepScore,
      avgHR: _hrHistory.isNotEmpty 
          ? _hrHistory.map((r) => r.bpm).reduce((a, b) => a + b) ~/ _hrHistory.length
          : 0,
      restingHR: _userProfilee.restingHR,
      maxHR: _hrHistory.isNotEmpty 
          ? _hrHistory.map((r) => r.bpm).reduce((a, b) => a > b ? a : b)
          : 0,
      avgHRV: _currentHRV ?? 0.0, // No fallback to default baseline
      steps: _todaySteps,
      distance: _todayDistance,
      calories: _todayCalories,
      activeCalories: _todayActiveCalories,
      activeMinutes: _todayActiveMinutes,
      floors: _todayFloors,
      avgSpO2: _currentSpO2?.toDouble(),
      avgTemperature: _currentTemperature,
      avgRespiratoryRate: _currentRespiratoryRate,
      avgStress: _currentStress,
    );
  }

  // ============== DATA HELPERS ==============

  /// Get HR data for chart
  List<Map<String, dynamic>> getHRChartData({int count = 60}) {
    var data = _hrHistory.length > count 
        ? _hrHistory.sublist(_hrHistory.length - count)
        : _hrHistory;
    
    return data.map((r) => {
      'time': r.timestamp,
      'hr': r.bpm,
      'zone': r.zone.index,
    }).toList();
  }

  /// Get sleep stage data for chart
  List<Map<String, dynamic>> getSleepStageChartData() {
    if (_lastSleepAnalysis == null) return [];
    
    return _lastSleepAnalysis!.stages.map((stage) => {
      'start': stage.startTime,
      'end': stage.endTime,
      'stage': stage.type.index,
      'stageName': _stageName(stage.type),
    }).toList();
  }

  String _stageName(SleepStageType type) {
    switch (type) {
      case SleepStageType.awake: return 'Awake';
      case SleepStageType.light: return 'Light';
      case SleepStageType.deep: return 'Deep';
      case SleepStageType.rem: return 'REM';
    }
  }

  /// Get time in HR zones
  Map<HeartRateZone, Duration> getTimeInZones() {
    return _algorithmService.getTimeInZones();
  }

  /// Get comprehensive health snapshot
  HealthSnapshot getHealthSnapshot() {
    return HealthSnapshot(
      timestamp: DateTime.now(),
      isConnected: _isConnected,
      deviceName: _connectedDeviceName,
      batteryLevel: _batteryLevel,
      currentHR: _currentHR,
      currentHRV: _currentHRV,
      currentSpO2: _currentSpO2,
      currentTemperature: _currentTemperature,
      currentRespiratoryRate: _currentRespiratoryRate,
      currentStress: _currentStress,
      todaySteps: _todaySteps,
      todayDistance: _todayDistance,
      todayCalories: _todayCalories,
      todayActiveCalories: _todayActiveCalories,
      todayActiveMinutes: _todayActiveMinutes,
      currentStrain: _strainScore,
      recoveryScore: _recoveryScore,
      sleepScore: _sleepScore,
      currentActivity: _currentActivity,
      activityDuration: _activityDuration,
    );
  }

  // ============== USER PROFILE ==============

  /// Set user profile (marks profile as loaded — enables BMR calculation)
  void setUserProfilee(UserHealthProfilee profile) {
    _userProfilee = profile;
    _userProfileLoaded = true;
    _algorithmService.setUserProfilee(profile);
    _updateCalculations();
    notifyListeners();
  }

  /// Update user profile
  void updateUserProfilee({
    int? age,
    double? heightCm,
    double? weightKg,
    Gender? gender,
    int? restingHR,
    double? baselineHRV,
    double? sleepNeedHours,
    int? stepsGoal,
    double? caloriesGoal,
  }) {
    _userProfilee = UserHealthProfilee(
      age: age ?? _userProfilee.age,
      heightCm: heightCm ?? _userProfilee.heightCm,
      weightKg: weightKg ?? _userProfilee.weightKg,
      gender: gender ?? _userProfilee.gender,
      restingHR: restingHR ?? _userProfilee.restingHR,
      baselineHRV: baselineHRV ?? _userProfilee.baselineHRV,
      sleepNeedHours: sleepNeedHours ?? _userProfilee.sleepNeedHours,
      stepsGoal: stepsGoal ?? _userProfilee.stepsGoal,
      caloriesGoal: caloriesGoal ?? _userProfilee.caloriesGoal,
    );
    _userProfileLoaded = true;
    _algorithmService.setUserProfilee(_userProfilee);
    _updateCalculations();
    notifyListeners();
  }

  // ============== FORMATTING HELPERS ==============

  /// Format duration
  String formatDuration(Duration d) {
    int hours = d.inHours;
    int minutes = d.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  /// Format distance
  String formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(2)} km';
    }
    return '${meters.toInt()} m';
  }

  /// Format calories
  String formatCalories(double cal) {
    return '${cal.toInt()} kcal';
  }

  /// Get recovery zone color
  String getRecoveryZoneColor(int score) {
    if (score >= 67) return 'green';
    if (score >= 34) return 'yellow';
    return 'red';
  }


  // ============== GPS TRACKING ==============

  /// Start GPS tracking
  Future<bool> startGpsTracking() async {
    final success = await _gpsService.startTracking();
    if (success) {
      _isGpsTracking = true;
      _gpsDistance = 0;
      _gpsSpeed = 0;
      _gpsTrackingStartTime = DateTime.now();
      // Save baseline values to avoid double counting
      _gpsTrackingBaseActiveMinutes = _todayActiveMinutes;
      _gpsTrackingBaseCalories = _todayActiveCalories;
      notifyListeners();
    }
    return success;
  }

  /// Stop GPS tracking
  Future<void> stopGpsTracking() async {
    await _gpsService.stopTracking();
    _isGpsTracking = false;
    _gpsTrackingStartTime = null;
    _gpsTrackingBaseActiveMinutes = 0;
    _gpsTrackingBaseCalories = 0;
    _gpsStrain = 0.0; // Reset GPS strain
    notifyListeners();
  }

  /// Get current location (one-time)
  Future<Position?> getCurrentGpsLocation() async {
    final position = await _gpsService.getCurrentLocation();
    if (position != null) {
      _currentLocation = position;
      notifyListeners();
    }
    return position;
  }

  /// Reset GPS tracking data
  void resetGpsTracking() {
    _gpsService.reset();
    _gpsDistance = 0;
    _gpsSpeed = 0;
    _gpsElevation = 0;
    notifyListeners();
  }

  /// Update activity metrics during GPS tracking
  void _updateGpsActivityMetrics() {
    if (!_isGpsTracking || _gpsTrackingStartTime == null) return;
    
    final duration = DateTime.now().difference(_gpsTrackingStartTime!);
    
    // Calculate active minutes from GPS tracking duration
    // If speed > 0, user is active
    if (_gpsSpeed > 0.5) { // > 0.5 km/h = active
      final minutesActive = duration.inSeconds / 60.0;
      // Add only the new minutes (not cumulative)
      _todayActiveMinutes = _gpsTrackingBaseActiveMinutes + minutesActive.round();
      
      // Estimate calories from distance and speed
      // Running: ~1 kcal per kg per km
      // Walking: ~0.5 kcal per kg per km
      final isRunning = _gpsSpeed > 5.0; // > 5 km/h = running
      final caloriesPerKm = isRunning 
          ? _userProfilee.weightKg * 1.0 
          : _userProfilee.weightKg * 0.5;
      
      final distanceKm = _gpsDistance / 1000.0;
      final estimatedCalories = caloriesPerKm * distanceKm;
      
      // Update active calories (GPS-based, not cumulative with BLE)
      _todayActiveCalories = _gpsTrackingBaseCalories + estimatedCalories;
      
      // Update total calories — only include BMR if user profile loaded
      _todayCalories = (_userProfileLoaded ? _userProfilee.bmr : 0) + _todayActiveCalories;
      
      // Update strain based on GPS activity
      // Higher speed and distance = higher strain
      // Calculate GPS strain separately to avoid double counting with BLE HR-based strain
      // The `distanceKm` variable is already defined above.
      _gpsStrain = (distanceKm * (isRunning ? 0.8 : 0.4)).clamp(0.0, 5.0);
      
      // Use GPS strain when GPS tracking is active, otherwise use algorithm service strain
      // This prevents double counting since algorithm service also calculates strain from HR
      _strainScore = _gpsStrain.clamp(0.0, 21.0);
      
      // Update Recovery score when strain changes
      // Note: Recovery uses previous day strain, but we update it to reflect current activity impact
      _recoveryScore = _algorithmService.calculateRecoveryScore(
        lastNightSleep: _lastSleepSession,
        previousDayStrain: _strainScore, // Current strain affects recovery
      );
    }
    
    // Always update calculations to ensure all metrics are synchronized
    _updateCalculations();
  }

  // ============== CLEANUP ==============

  Future<void> _syncMetricsToBackend() async {
    // Only sync when we have real sensor data (device connected and HR > 0)
    if (!_isConnected || _currentHR <= 0) {
      print('⏸️ Skipping sync — no real sensor data');
      return;
    }
    
    try {
      // Save current vitals
      await _metricsService.saveMetrics(
        heartRate: _currentHR,
        hrv: _currentHRV,
        spO2: _currentSpO2,
        temperature: _currentTemperature,
        respiratoryRate: _currentRespiratoryRate,
        stressLevel: _currentStress,
        steps: _todaySteps,
        distance: _todayDistance,
        calories: _todayCalories,
        activeMinutes: _todayActiveMinutes,
      );
      
      // Save daily summary only if we have meaningful data
      if (_recoveryScore > 0 || _strainScore > 0 || _todaySteps > 0) {
        await _metricsService.saveDailySummary(
          recoveryScore: _recoveryScore,
          strainScore: _strainScore,
          sleepScore: _sleepScore,
          steps: _todaySteps,
          distance: _todayDistance,
          calories: _todayCalories,
          activeMinutes: _todayActiveMinutes,
          avgHR: _currentHR.toDouble(),
          avgHRV: _currentHRV,
          avgTemperature: _currentTemperature,
          avgStress: _currentStress.toDouble(),
        );
      }
      
      print('✅ Metrics synced to backend');
    } catch (e) {
      print('❌ Error syncing metrics: $e');
    }
  }

  /// Manually trigger sync
  Future<void> syncNow() async {
    await _syncMetricsToBackend();
  }

  @override
  void dispose() {
    for (var sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    _metricsTimer?.cancel();
    _gpsService.dispose();
    super.dispose();
  }
}
