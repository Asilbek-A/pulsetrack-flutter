import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../models/health_data.dart';
import '../models/device_capabilities.dart';

/// Standard BLE UUIDs for health services
class BleUuids {
  // Heart Rate Service (Standard)
  static const String heartRateService = '0000180d-0000-1000-8000-00805f9b34fb';
  static const String heartRateMeasurement = '00002a37-0000-1000-8000-00805f9b34fb';
  static const String bodySensorLocation = '00002a38-0000-1000-8000-00805f9b34fb';
  
  // Battery Service (Standard)
  static const String batteryService = '0000180f-0000-1000-8000-00805f9b34fb';
  static const String batteryLevel = '00002a19-0000-1000-8000-00805f9b34fb';
  
  // Device Information (Standard)
  static const String deviceInfoService = '0000180a-0000-1000-8000-00805f9b34fb';
  static const String manufacturerName = '00002a29-0000-1000-8000-00805f9b34fb';
  static const String modelNumber = '00002a24-0000-1000-8000-00805f9b34fb';
  static const String firmwareRevision = '00002a26-0000-1000-8000-00805f9b34fb';
  
  // SpO2 / Pulse Oximeter Service (Standard)
  static const String pulseOximeterService = '00001822-0000-1000-8000-00805f9b34fb';
  static const String plxSpotCheck = '00002a5e-0000-1000-8000-00805f9b34fb';
  static const String plxContinuous = '00002a5f-0000-1000-8000-00805f9b34fb';
  
  // Health Thermometer Service (Standard)
  static const String healthThermometerService = '00001809-0000-1000-8000-00805f9b34fb';
  static const String temperatureMeasurement = '00002a1c-0000-1000-8000-00805f9b34fb';
  
  // Running Speed and Cadence (Standard)
  static const String runningSpeedService = '00001814-0000-1000-8000-00805f9b34fb';
  static const String rscMeasurement = '00002a53-0000-1000-8000-00805f9b34fb';
  
  // Cycling Speed and Cadence (Standard)
  static const String cyclingSpeedService = '00001816-0000-1000-8000-00805f9b34fb';
  static const String cscMeasurement = '00002a5b-0000-1000-8000-00805f9b34fb';
  
  // User Data Service (Standard)
  static const String userDataService = '0000181c-0000-1000-8000-00805f9b34fb';
  
  // ============ Huawei Band Specific ============
  static const String huaweiService1 = '0000fee0-0000-1000-8000-00805f9b34fb';
  static const String huaweiService2 = '0000fee1-0000-1000-8000-00805f9b34fb';
  static const String huaweiCharSteps = '00000007-0000-3512-2118-0009af100700';
  static const String huaweiCharActivity = '00000008-0000-3512-2118-0009af100700';
  static const String huaweiCharSleep = '00000009-0000-3512-2118-0009af100700';
  
  // ============ Xiaomi Mi Band Specific ============
  static const String miService1 = '0000fee0-0000-1000-8000-00805f9b34fb';
  static const String miService2 = '0000fee1-0000-1000-8000-00805f9b34fb';
  static const String miCharSteps = '00000007-0000-3512-2118-0009af100700';
  static const String miCharActivity = '00000005-0000-3512-2118-0009af100700';
  static const String miCharHR = '00002a37-0000-1000-8000-00805f9b34fb';
  
  // ============ Generic Fitness Band ============
  static const String genericFitnessService = '0000fff0-0000-1000-8000-00805f9b34fb';
  static const String genericCharHR = '0000fff1-0000-1000-8000-00805f9b34fb';
  static const String genericCharSteps = '0000fff2-0000-1000-8000-00805f9b34fb';
  static const String genericCharSleep = '0000fff3-0000-1000-8000-00805f9b34fb';
}

/// Device type detection
enum DeviceType {
  huawei,
  xiaomi,
  fitbit,
  garmin,
  samsung,
  apple,
  generic,
  unknown
}

/// BLE Health Service - manages connection and data reading from fitness bands
class BleHealthService {
  static final BleHealthService _instance = BleHealthService._internal();
  factory BleHealthService() => _instance;
  BleHealthService._internal();

  BluetoothDevice? _connectedDevice;
  DeviceType _deviceType = DeviceType.unknown;
  DeviceCapabilities _capabilities = DeviceCapabilities.none();
  
  // Subscriptions
  StreamSubscription? _hrSubscription;
  StreamSubscription? _connectionSubscription;
  StreamSubscription? _spo2Subscription;
  StreamSubscription? _tempSubscription;
  StreamSubscription? _stepsSubscription;
  StreamSubscription? _activitySubscription;

  // Stream controllers for real-time data
  final _heartRateController = StreamController<HeartRateReading>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();
  final _deviceInfoController = StreamController<Map<String, dynamic>>.broadcast();
  final _batteryController = StreamController<int>.broadcast();
  final _spo2Controller = StreamController<SpO2Reading>.broadcast();
  final _temperatureController = StreamController<TemperatureReading>.broadcast();
  final _stepsController = StreamController<StepsReading>.broadcast();
  final _activityController = StreamController<ActivityReading>.broadcast();
  final _accelerometerController = StreamController<AccelerometerReading>.broadcast();
  final _respiratoryController = StreamController<RespiratoryReading>.broadcast();

  // Data storage for calculations
  final List<int> _rrIntervals = [];
  final List<HeartRateReading> _hrHistory = [];
  final List<SpO2Reading> _spo2History = [];
  final List<TemperatureReading> _tempHistory = [];
  final List<AccelerometerReading> _accelHistory = [];
  
  // Today's cumulative data
  int _todaySteps = 0;
  double _todayDistance = 0;
  double _todayCalories = 0;
  int _todayActiveMinutes = 0;
  int _todayFloors = 0;

  // Streams
  Stream<HeartRateReading> get heartRateStream => _heartRateController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;
  Stream<Map<String, dynamic>> get deviceInfoStream => _deviceInfoController.stream;
  Stream<int> get batteryStream => _batteryController.stream;
  Stream<SpO2Reading> get spo2Stream => _spo2Controller.stream;
  Stream<TemperatureReading> get temperatureStream => _temperatureController.stream;
  Stream<StepsReading> get stepsStream => _stepsController.stream;
  Stream<ActivityReading> get activityStream => _activityController.stream;
  Stream<AccelerometerReading> get accelerometerStream => _accelerometerController.stream;
  Stream<RespiratoryReading> get respiratoryStream => _respiratoryController.stream;

  // Getters
  bool get isConnected => _connectedDevice != null;
  String? get connectedDeviceName => _connectedDevice?.platformName;
  DeviceType get deviceType => _deviceType;
  DeviceCapabilities get capabilities => _capabilities;
  List<HeartRateReading> get hrHistory => List.unmodifiable(_hrHistory);
  List<SpO2Reading> get spo2History => List.unmodifiable(_spo2History);
  List<TemperatureReading> get tempHistory => List.unmodifiable(_tempHistory);
  int get todaySteps => _todaySteps;
  double get todayDistance => _todayDistance;
  double get todayCalories => _todayCalories;
  int get todayActiveMinutes => _todayActiveMinutes;

  /// Scan for BLE devices
  Future<List<ScanResult>> scanDevices({Duration timeout = const Duration(seconds: 15)}) async {
    List<ScanResult> results = [];
    
    // Check if Bluetooth is on
    if (await FlutterBluePlus.adapterState.first != BluetoothAdapterState.on) {
      throw Exception('Bluetooth is not enabled');
    }

    // Start scanning with service filters for fitness devices
    await FlutterBluePlus.startScan(
      timeout: timeout,
      withServices: [
        Guid(BleUuids.heartRateService),
        Guid(BleUuids.huaweiService1),
        Guid(BleUuids.miService1),
        Guid(BleUuids.genericFitnessService),
      ],
    );
    
    // Collect results
    await Future.delayed(timeout);
    results = FlutterBluePlus.lastScanResults;
    
    // Also do a general scan for devices with names
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));
    await Future.delayed(const Duration(seconds: 5));
    var allResults = FlutterBluePlus.lastScanResults;
    
    // Merge results
    for (var r in allResults) {
      if (!results.any((existing) => existing.device.remoteId == r.device.remoteId)) {
        results.add(r);
      }
    }
    
    // Filter to only show devices with names
    return results.where((r) => r.device.platformName.isNotEmpty).toList();
  }

  /// Stop scanning
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  /// Detect device type from name
  DeviceType _detectDeviceType(String name) {
    String lowerName = name.toLowerCase();
    if (lowerName.contains('huawei') || lowerName.contains('honor') || lowerName.contains('band')) {
      return DeviceType.huawei;
    }
    if (lowerName.contains('mi') || lowerName.contains('xiaomi') || lowerName.contains('amazfit')) {
      return DeviceType.xiaomi;
    }
    if (lowerName.contains('fitbit')) {
      return DeviceType.fitbit;
    }
    if (lowerName.contains('garmin')) {
      return DeviceType.garmin;
    }
    if (lowerName.contains('samsung') || lowerName.contains('galaxy')) {
      return DeviceType.samsung;
    }
    if (lowerName.contains('apple') || lowerName.contains('watch')) {
      return DeviceType.apple;
    }
    return DeviceType.generic;
  }

  /// Connect to a device
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      print('Connecting to ${device.platformName}...');
      
      // Disconnect from current device if any
      if (_connectedDevice != null) {
        await disconnect();
      }

      // Connect with longer timeout
      await device.connect(timeout: const Duration(seconds: 30));
      _connectedDevice = device;
      _deviceType = _detectDeviceType(device.platformName);
      
      // Try to negotiate MTU for better performance (especially for Huawei)
      try {
        await device.requestMtu(512);
        print('MTU negotiated: 512');
      } catch (e) {
        print('MTU negotiation failed (non-critical): $e');
      }

      _connectionController.add(true);

      // Listen to connection state changes
      _connectionSubscription = device.connectionState.listen((state) {
        print('Connection state changed: $state');
        if (state == BluetoothConnectionState.disconnected) {
          _handleDisconnect();
        }
      });

      // Discover services and start reading data
      await _discoverAndSubscribe(device);
      
      // Read device info and battery
      await _readDeviceInfo(device);
      await _readBattery(device);

      print('Connected to ${device.platformName} (Type: $_deviceType)');
      return true;
    } catch (e) {
      print('Connection error: $e');
      _connectionController.add(false);
      return false;
    }
  }

  /// Disconnect from current device
  Future<void> disconnect() async {
    _cancelAllSubscriptions();

    if (_connectedDevice != null) {
      try {
        await _connectedDevice!.disconnect();
      } catch (e) {
        print('Disconnect error: $e');
      }
      _connectedDevice = null;
    }
    
    _deviceType = DeviceType.unknown;
    _connectionController.add(false);
  }

  void _cancelAllSubscriptions() {
    _hrSubscription?.cancel();
    _hrSubscription = null;
    _connectionSubscription?.cancel();
    _connectionSubscription = null;
    _spo2Subscription?.cancel();
    _spo2Subscription = null;
    _tempSubscription?.cancel();
    _tempSubscription = null;
    _stepsSubscription?.cancel();
    _stepsSubscription = null;
    _activitySubscription?.cancel();
    _activitySubscription = null;
  }

  /// Discover services and subscribe to all available characteristics
  Future<void> _discoverAndSubscribe(BluetoothDevice device) async {
    List<BluetoothService> services = await device.discoverServices();
    
    print('Found ${services.length} services');
    
    // Get base capabilities from device name
    _capabilities = KnownDeviceProfilees.getProfilee(device.platformName);
    
    // Detect additional capabilities from discovered services
    bool foundHR = false;
    bool foundSpO2 = false;
    bool foundTemp = false;
    bool foundSteps = false;
    bool foundBattery = false;
    
    for (var service in services) {
      String serviceUuid = service.uuid.toString().toLowerCase();
      print('Service: $serviceUuid');
      
      // Heart Rate Service
      if (serviceUuid.contains('180d')) {
        foundHR = true;
        await _subscribeToHeartRate(service);
      }
      
      // SpO2 / Pulse Oximeter Service
      if (serviceUuid.contains('1822')) {
        foundSpO2 = true;
        await _subscribeToSpO2(service);
      }
      
      // Health Thermometer Service
      if (serviceUuid.contains('1809')) {
        foundTemp = true;
        await _subscribeToTemperature(service);
      }
      
      // Battery Service
      if (serviceUuid.contains('180f')) {
        foundBattery = true;
      }
      
      // Huawei specific services
      if (serviceUuid.contains('fee0') || serviceUuid.contains('fee1')) {
        foundSteps = true;
        await _subscribeToHuaweiService(service);
      }
      
      // Mi Band / Xiaomi specific
      if (serviceUuid.contains('fee0') || serviceUuid.contains('1811')) {
        foundSteps = true;
      }
      
      // Running Speed and Cadence
      if (serviceUuid.contains('1814')) {
        foundSteps = true;
        await _subscribeToRunningSpeed(service);
      }
    }
    
    // Update capabilities based on actual discovered services
    _capabilities = _capabilities.copyWith(
      hasHeartRate: foundHR || _capabilities.hasHeartRate,
      hasHRV: foundHR || _capabilities.hasHRV, // HRV comes with HR
      hasSpO2: foundSpO2 || _capabilities.hasSpO2,
      hasTemperature: foundTemp || _capabilities.hasTemperature,
      hasSteps: foundSteps || _capabilities.hasSteps,
      hasBattery: foundBattery || _capabilities.hasBattery,
      // These are calculated from HR, so available if HR is available
      hasStress: foundHR || _capabilities.hasStress,
      hasRespiratoryRate: foundHR || _capabilities.hasRespiratoryRate,
      hasCalories: foundHR || _capabilities.hasCalories,
      hasSleep: foundHR || _capabilities.hasSleep,
    );
    
    print('Device capabilities: $_capabilities');
  }

  /// Subscribe to heart rate notifications
  Future<void> _subscribeToHeartRate(BluetoothService service) async {
    for (var char in service.characteristics) {
      String charUuid = char.uuid.toString().toLowerCase();
      
      // Heart Rate Measurement
      if (charUuid.contains('2a37')) {
        print('  Found Heart Rate Measurement characteristic');
        
        try {
          await char.setNotifyValue(true);
          _hrSubscription = char.onValueReceived.listen((value) {
            _parseHeartRateData(Uint8List.fromList(value));
          });
          print('  Subscribed to Heart Rate notifications');
        } catch (e) {
          print('  Error subscribing to HR: $e');
        }
      }
    }
  }

  /// Subscribe to SpO2 notifications
  Future<void> _subscribeToSpO2(BluetoothService service) async {
    for (var char in service.characteristics) {
      String charUuid = char.uuid.toString().toLowerCase();
      
      // PLX Continuous Measurement or Spot Check
      if (charUuid.contains('2a5f') || charUuid.contains('2a5e')) {
        print('  Found SpO2 characteristic');
        
        try {
          await char.setNotifyValue(true);
          _spo2Subscription = char.onValueReceived.listen((value) {
            _parseSpO2Data(Uint8List.fromList(value));
          });
          print('  Subscribed to SpO2 notifications');
        } catch (e) {
          print('  Error subscribing to SpO2: $e');
        }
      }
    }
  }

  /// Subscribe to temperature notifications
  Future<void> _subscribeToTemperature(BluetoothService service) async {
    for (var char in service.characteristics) {
      String charUuid = char.uuid.toString().toLowerCase();
      
      // Temperature Measurement
      if (charUuid.contains('2a1c')) {
        print('  Found Temperature characteristic');
        
        try {
          await char.setNotifyValue(true);
          _tempSubscription = char.onValueReceived.listen((value) {
            _parseTemperatureData(Uint8List.fromList(value));
          });
          print('  Subscribed to Temperature notifications');
        } catch (e) {
          print('  Error subscribing to Temperature: $e');
        }
      }
    }
  }

  /// Subscribe to Huawei-specific services
  Future<void> _subscribeToHuaweiService(BluetoothService service) async {
    for (var char in service.characteristics) {
      String charUuid = char.uuid.toString().toLowerCase();
      print('  Huawei characteristic: $charUuid');
      
      // Try to read steps data
      if (char.properties.read) {
        try {
          var value = await char.read();
          _parseHuaweiData(charUuid, Uint8List.fromList(value));
        } catch (e) {
          print('  Error reading Huawei data: $e');
        }
      }
      
      // Subscribe to notifications if supported
      if (char.properties.notify) {
        try {
          await char.setNotifyValue(true);
          char.onValueReceived.listen((value) {
            _parseHuaweiData(charUuid, Uint8List.fromList(value));
          });
        } catch (e) {
          print('  Error subscribing to Huawei char: $e');
        }
      }
    }
  }

  /// Subscribe to Running Speed and Cadence
  Future<void> _subscribeToRunningSpeed(BluetoothService service) async {
    for (var char in service.characteristics) {
      String charUuid = char.uuid.toString().toLowerCase();
      
      if (charUuid.contains('2a53')) {
        print('  Found RSC Measurement characteristic');
        
        try {
          await char.setNotifyValue(true);
          char.onValueReceived.listen((value) {
            _parseRSCData(Uint8List.fromList(value));
          });
          print('  Subscribed to RSC notifications');
        } catch (e) {
          print('  Error subscribing to RSC: $e');
        }
      }
    }
  }

  /// Parse heart rate data according to BLE Heart Rate Profilee spec
  void _parseHeartRateData(Uint8List data) {
    if (data.isEmpty) return;

    int flags = data[0];
    bool isFormat16Bit = (flags & 0x01) != 0;
    bool hasEnergyExpended = (flags & 0x08) != 0;
    bool hasRRInterval = (flags & 0x10) != 0;

    int offset = 1;
    int heartRate;

    // Parse heart rate value
    if (isFormat16Bit) {
      if (data.length < 3) return;
      heartRate = data[offset] | (data[offset + 1] << 8);
      offset += 2;
    } else {
      heartRate = data[offset];
      offset += 1;
    }

    // Skip energy expended if present
    if (hasEnergyExpended) {
      offset += 2;
    }

    // Parse R-R intervals if present (for HRV calculation)
    int? rrInterval;
    if (hasRRInterval && offset < data.length - 1) {
      int rrRaw = data[offset] | (data[offset + 1] << 8);
      rrInterval = (rrRaw * 1000 ~/ 1024);
      
      // Store for HRV calculation
      if (rrInterval > 300 && rrInterval < 2000) {
        _rrIntervals.add(rrInterval);
        if (_rrIntervals.length > 500) {
          _rrIntervals.removeAt(0);
        }
      }
    }

    // Create reading
    final reading = HeartRateReading(
      timestamp: DateTime.now(),
      bpm: heartRate,
      rrInterval: rrInterval,
    );

    // Store in history
    _hrHistory.add(reading);
    if (_hrHistory.length > 7200) { // 2 hours of data
      _hrHistory.removeAt(0);
    }

    // Emit to stream
    _heartRateController.add(reading);

    // Calculate respiratory rate from HR variability
    _calculateRespiratoryRate();

    print('HR: $heartRate bpm${rrInterval != null ? ', RR: ${rrInterval}ms' : ''}');
  }

  /// Parse SpO2 data
  void _parseSpO2Data(Uint8List data) {
    if (data.length < 3) return;

    // Parse SpO2 percentage
    int spo2 = data[1];
    int? perfusionIndex = data.length > 3 ? data[3] : null;

    final reading = SpO2Reading(
      timestamp: DateTime.now(),
      percentage: spo2,
      perfusionIndex: perfusionIndex,
    );

    _spo2History.add(reading);
    if (_spo2History.length > 1000) {
      _spo2History.removeAt(0);
    }

    _spo2Controller.add(reading);
    print('SpO2: $spo2%');
  }

  /// Parse temperature data
  void _parseTemperatureData(Uint8List data) {
    if (data.length < 4) return;

    // IEEE 11073 FLOAT format
    int mantissa = data[1] | (data[2] << 8) | ((data[3] & 0x0F) << 16);
    int exponent = (data[3] >> 4) & 0x0F;
    if (exponent > 7) exponent -= 16;
    
    double celsius = mantissa * _pow10(exponent);

    final reading = TemperatureReading(
      timestamp: DateTime.now(),
      celsius: celsius,
      location: TemperatureLocation.wrist,
    );

    _tempHistory.add(reading);
    if (_tempHistory.length > 1000) {
      _tempHistory.removeAt(0);
    }

    _temperatureController.add(reading);
    print('Temperature: ${celsius.toStringAsFixed(1)}°C');
  }

  /// Parse Huawei-specific data
  void _parseHuaweiData(String charUuid, Uint8List data) {
    print('  Huawei data (${charUuid.substring(4, 8)}): ${data.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
    
    // Try to parse steps data (common format)
    if (data.length >= 4) {
      int value = data[0] | (data[1] << 8) | (data[2] << 16) | (data[3] << 24);
      
      // If it looks like a step count (reasonable range)
      if (value > 0 && value < 100000) {
        _todaySteps = value;
        _todayDistance = value * 0.75; // Approximate: 0.75m per step
        
        final reading = StepsReading(
          timestamp: DateTime.now(),
          steps: _todaySteps,
          distance: _todayDistance,
        );
        
        _stepsController.add(reading);
        print('  Steps: $_todaySteps');
      }
    }
  }

  /// Parse Running Speed and Cadence data
  void _parseRSCData(Uint8List data) {
    if (data.length < 4) return;

    int flags = data[0];
    bool hasStrideLength = (flags & 0x01) != 0;
    bool hasTotalDistance = (flags & 0x02) != 0;
    bool isWalking = (flags & 0x04) == 0;

    int offset = 1;
    
    // Instantaneous speed (1/256 m/s)
    int speedRaw = data[offset] | (data[offset + 1] << 8);
    double speedMs = speedRaw / 256.0;
    offset += 2;

    // Cadence (steps/min)
    int cadence = data[offset];
    offset += 1;

    // Stride length if present
    int? strideLength;
    if (hasStrideLength && offset + 2 <= data.length) {
      strideLength = data[offset] | (data[offset + 1] << 8);
      offset += 2;
    }

    // Total distance if present
    if (hasTotalDistance && offset + 4 <= data.length) {
      int distanceRaw = data[offset] | (data[offset + 1] << 8) | 
                        (data[offset + 2] << 16) | (data[offset + 3] << 24);
      _todayDistance = distanceRaw / 10.0; // decimeters to meters
    }

    final activity = ActivityReading(
      timestamp: DateTime.now(),
      steps: cadence,
      calories: 0,
      activeMinutes: 0,
      type: isWalking ? ActivityType.walking : ActivityType.running,
      intensity: speedMs > 3 ? ActivityIntensity.vigorous : ActivityIntensity.moderate,
      distance: _todayDistance,
    );

    _activityController.add(activity);
    print('RSC: Speed=${speedMs.toStringAsFixed(2)}m/s, Cadence=$cadence');
  }

  /// Read device info
  Future<void> _readDeviceInfo(BluetoothDevice device) async {
    Map<String, dynamic> info = {
      'name': device.platformName,
      'id': device.remoteId.toString(),
      'type': _deviceType.name,
    };

    try {
      List<BluetoothService> services = await device.discoverServices();
      
      for (var service in services) {
        if (service.uuid.toString().toLowerCase().contains('180a')) {
          for (var char in service.characteristics) {
            String charUuid = char.uuid.toString().toLowerCase();
            
            if (charUuid.contains('2a29')) {
              var value = await char.read();
              info['manufacturer'] = String.fromCharCodes(value);
            }
            if (charUuid.contains('2a24')) {
              var value = await char.read();
              info['model'] = String.fromCharCodes(value);
            }
            if (charUuid.contains('2a26')) {
              var value = await char.read();
              info['firmware'] = String.fromCharCodes(value);
            }
          }
        }
      }
    } catch (e) {
      print('Error reading device info: $e');
    }

    _deviceInfoController.add(info);
  }

  /// Read battery level
  Future<void> _readBattery(BluetoothDevice device) async {
    try {
      List<BluetoothService> services = await device.discoverServices();
      
      for (var service in services) {
        if (service.uuid.toString().toLowerCase().contains('180f')) {
          for (var char in service.characteristics) {
            if (char.uuid.toString().toLowerCase().contains('2a19')) {
              var value = await char.read();
              if (value.isNotEmpty) {
                _batteryController.add(value[0]);
                print('Battery: ${value[0]}%');
              }
              
              // Subscribe to battery notifications
              if (char.properties.notify) {
                await char.setNotifyValue(true);
                char.onValueReceived.listen((value) {
                  if (value.isNotEmpty) {
                    _batteryController.add(value[0]);
                  }
                });
              }
            }
          }
        }
      }
    } catch (e) {
      print('Error reading battery: $e');
    }
  }

  /// Calculate HRV (comprehensive)
  HRVReading? calculateHRV() {
    if (_rrIntervals.length < 20) return null;

    List<int> intervals = _rrIntervals.toList();
    int n = intervals.length;

    // Calculate RMSSD
    double sumSquaredDiffs = 0;
    int count50 = 0;
    for (int i = 1; i < n; i++) {
      double diff = (intervals[i] - intervals[i - 1]).toDouble();
      sumSquaredDiffs += diff * diff;
      if (diff.abs() > 50) count50++;
    }
    double rmssd = _sqrt(sumSquaredDiffs / (n - 1));

    // Calculate SDNN
    double mean = intervals.reduce((a, b) => a + b) / n;
    double sumSquaredDeviations = 0;
    for (var rr in intervals) {
      double deviation = rr - mean;
      sumSquaredDeviations += deviation * deviation;
    }
    double sdnn = _sqrt(sumSquaredDeviations / n);

    // Calculate pNN50
    double pnn50 = (count50 / (n - 1)) * 100;

    return HRVReading(
      timestamp: DateTime.now(),
      rmssd: rmssd,
      sdnn: sdnn,
      pnn50: pnn50,
      sampleCount: n,
    );
  }

  /// Calculate respiratory rate from HRV
  void _calculateRespiratoryRate() {
    if (_rrIntervals.length < 60) return;
    
    // Use RSA (Respiratory Sinus Arrhythmia) method
    // HR increases during inhalation and decreases during exhalation
    
    List<int> recent = _rrIntervals.sublist(_rrIntervals.length - 60);
    
    // Count oscillation cycles in the RR intervals
    int cycles = 0;
    bool increasing = false;
    
    for (int i = 1; i < recent.length; i++) {
      if (recent[i] > recent[i - 1] && !increasing) {
        increasing = true;
      } else if (recent[i] < recent[i - 1] && increasing) {
        increasing = false;
        cycles++;
      }
    }
    
    // Estimate respiratory rate (breaths per minute)
    double respiratoryRate = cycles.toDouble();
    
    if (respiratoryRate >= 8 && respiratoryRate <= 30) {
      _respiratoryController.add(RespiratoryReading(
        timestamp: DateTime.now(),
        breathsPerMinute: respiratoryRate,
      ));
    }
  }

  /// Get average HR for a time period
  int getAverageHR({Duration period = const Duration(minutes: 5)}) {
    if (_hrHistory.isEmpty) return 0;
    
    final cutoff = DateTime.now().subtract(period);
    final recentReadings = _hrHistory.where((r) => r.timestamp.isAfter(cutoff)).toList();
    
    if (recentReadings.isEmpty) return _hrHistory.last.bpm;
    
    return (recentReadings.map((r) => r.bpm).reduce((a, b) => a + b) / recentReadings.length).round();
  }

  /// Get resting HR (lowest 5-minute average)
  int? getRestingHR() {
    if (_hrHistory.length < 30) return null;
    
    int minAvg = 999;
    for (int i = 0; i <= _hrHistory.length - 30; i++) {
      var window = _hrHistory.sublist(i, i + 30);
      int avg = (window.map((r) => r.bpm).reduce((a, b) => a + b) / 30).round();
      if (avg < minAvg && avg > 30) minAvg = avg;
    }
    
    return minAvg < 999 ? minAvg : null;
  }

  /// Get max HR today
  int? getMaxHR() {
    if (_hrHistory.isEmpty) return null;
    return _hrHistory.map((r) => r.bpm).reduce((a, b) => a > b ? a : b);
  }

  /// Get latest SpO2 reading
  SpO2Reading? getLatestSpO2() {
    return _spo2History.isNotEmpty ? _spo2History.last : null;
  }

  /// Get latest temperature reading
  TemperatureReading? getLatestTemperature() {
    return _tempHistory.isNotEmpty ? _tempHistory.last : null;
  }

  void _handleDisconnect() {
    print('Device disconnected');
    _connectedDevice = null;
    _deviceType = DeviceType.unknown;
    _capabilities = DeviceCapabilities.none();
    _connectionController.add(false);
    _cancelAllSubscriptions();
  }

  /// Reset daily data
  void resetDailyData() {
    _todaySteps = 0;
    _todayDistance = 0;
    _todayCalories = 0;
    _todayActiveMinutes = 0;
    _todayFloors = 0;
  }

  double _sqrt(double x) {
    if (x <= 0) return 0;
    double guess = x / 2;
    for (int i = 0; i < 15; i++) {
      guess = (guess + x / guess) / 2;
    }
    return guess;
  }

  double _pow10(int exp) {
    double result = 1.0;
    if (exp >= 0) {
      for (int i = 0; i < exp; i++) result *= 10;
    } else {
      for (int i = 0; i < -exp; i++) result /= 10;
    }
    return result;
  }

  /// Clean up resources
  void dispose() {
    disconnect();
    _heartRateController.close();
    _connectionController.close();
    _deviceInfoController.close();
    _batteryController.close();
    _spo2Controller.close();
    _temperatureController.close();
    _stepsController.close();
    _activityController.close();
    _accelerometerController.close();
    _respiratoryController.close();
  }
}
