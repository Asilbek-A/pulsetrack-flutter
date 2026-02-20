/// Device Capabilities - qurilma qaysi ma'lumotlarni bera olishini aniqlash

class DeviceCapabilities {
  final bool hasHeartRate;
  final bool hasHRV;           // R-R interval orqali
  final bool hasSpO2;
  final bool hasTemperature;
  final bool hasSteps;
  final bool hasDistance;
  final bool hasCalories;
  final bool hasSleep;
  final bool hasStress;
  final bool hasRespiratoryRate;
  final bool hasBloodPressure;
  final bool hasECG;
  final bool hasBattery;
  final bool hasAccelerometer;
  final bool hasGyroscope;

  DeviceCapabilities({
    this.hasHeartRate = false,
    this.hasHRV = false,
    this.hasSpO2 = false,
    this.hasTemperature = false,
    this.hasSteps = false,
    this.hasDistance = false,
    this.hasCalories = false,
    this.hasSleep = false,
    this.hasStress = false,
    this.hasRespiratoryRate = false,
    this.hasBloodPressure = false,
    this.hasECG = false,
    this.hasBattery = false,
    this.hasAccelerometer = false,
    this.hasGyroscope = false,
  });

  /// No capabilities (not connected)
  static DeviceCapabilities none() => DeviceCapabilities();

  /// All capabilities (for testing)
  static DeviceCapabilities all() => DeviceCapabilities(
    hasHeartRate: true,
    hasHRV: true,
    hasSpO2: true,
    hasTemperature: true,
    hasSteps: true,
    hasDistance: true,
    hasCalories: true,
    hasSleep: true,
    hasStress: true,
    hasRespiratoryRate: true,
    hasBloodPressure: false,
    hasECG: false,
    hasBattery: true,
    hasAccelerometer: true,
    hasGyroscope: false,
  );

  /// Count of available features
  int get featureCount {
    int count = 0;
    if (hasHeartRate) count++;
    if (hasHRV) count++;
    if (hasSpO2) count++;
    if (hasTemperature) count++;
    if (hasSteps) count++;
    if (hasDistance) count++;
    if (hasCalories) count++;
    if (hasSleep) count++;
    if (hasStress) count++;
    if (hasRespiratoryRate) count++;
    if (hasBloodPressure) count++;
    if (hasECG) count++;
    return count;
  }

  DeviceCapabilities copyWith({
    bool? hasHeartRate,
    bool? hasHRV,
    bool? hasSpO2,
    bool? hasTemperature,
    bool? hasSteps,
    bool? hasDistance,
    bool? hasCalories,
    bool? hasSleep,
    bool? hasStress,
    bool? hasRespiratoryRate,
    bool? hasBloodPressure,
    bool? hasECG,
    bool? hasBattery,
    bool? hasAccelerometer,
    bool? hasGyroscope,
  }) {
    return DeviceCapabilities(
      hasHeartRate: hasHeartRate ?? this.hasHeartRate,
      hasHRV: hasHRV ?? this.hasHRV,
      hasSpO2: hasSpO2 ?? this.hasSpO2,
      hasTemperature: hasTemperature ?? this.hasTemperature,
      hasSteps: hasSteps ?? this.hasSteps,
      hasDistance: hasDistance ?? this.hasDistance,
      hasCalories: hasCalories ?? this.hasCalories,
      hasSleep: hasSleep ?? this.hasSleep,
      hasStress: hasStress ?? this.hasStress,
      hasRespiratoryRate: hasRespiratoryRate ?? this.hasRespiratoryRate,
      hasBloodPressure: hasBloodPressure ?? this.hasBloodPressure,
      hasECG: hasECG ?? this.hasECG,
      hasBattery: hasBattery ?? this.hasBattery,
      hasAccelerometer: hasAccelerometer ?? this.hasAccelerometer,
      hasGyroscope: hasGyroscope ?? this.hasGyroscope,
    );
  }

  @override
  String toString() {
    List<String> features = [];
    if (hasHeartRate) features.add('HR');
    if (hasHRV) features.add('HRV');
    if (hasSpO2) features.add('SpO2');
    if (hasTemperature) features.add('Temp');
    if (hasSteps) features.add('Steps');
    if (hasDistance) features.add('Distance');
    if (hasCalories) features.add('Calories');
    if (hasSleep) features.add('Sleep');
    if (hasStress) features.add('Stress');
    if (hasRespiratoryRate) features.add('RespRate');
    if (hasBloodPressure) features.add('BP');
    if (hasECG) features.add('ECG');
    return 'Capabilities: ${features.join(", ")}';
  }
}

/// Known device profiles with their typical capabilities
class KnownDeviceProfilees {
  static DeviceCapabilities getProfilee(String deviceName) {
    String name = deviceName.toLowerCase();
    
    // ========== HUAWEI ==========
    if (name.contains('huawei band 7') || name.contains('band 7')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: false,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasRespiratoryRate: false,
        hasBattery: true,
      );
    }
    if (name.contains('huawei band 8') || name.contains('band 8')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: true,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasRespiratoryRate: true,
        hasBattery: true,
      );
    }
    if (name.contains('huawei band 9') || name.contains('band 9')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: true,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasRespiratoryRate: true,
        hasBattery: true,
        hasAccelerometer: true,
      );
    }
    if (name.contains('huawei watch gt') || name.contains('watch gt')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: true,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasRespiratoryRate: true,
        hasBattery: true,
        hasECG: name.contains('gt 4') || name.contains('gt4'),
      );
    }
    if (name.contains('huawei') || name.contains('honor')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasBattery: true,
      );
    }

    // ========== XIAOMI / MI BAND ==========
    if (name.contains('mi band 7') || name.contains('mi smart band 7')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: false,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasBattery: true,
      );
    }
    if (name.contains('mi band 8') || name.contains('mi smart band 8')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: false,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasBattery: true,
        hasAccelerometer: true,
      );
    }
    if (name.contains('mi') || name.contains('xiaomi') || name.contains('redmi')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasBattery: true,
      );
    }

    // ========== AMAZFIT ==========
    if (name.contains('amazfit')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: false,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasBattery: true,
      );
    }

    // ========== SAMSUNG ==========
    if (name.contains('galaxy watch') || name.contains('galaxy fit')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: true,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasRespiratoryRate: true,
        hasBattery: true,
        hasECG: name.contains('watch'),
        hasBloodPressure: name.contains('watch'),
      );
    }

    // ========== FITBIT ==========
    if (name.contains('fitbit')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: true,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasRespiratoryRate: true,
        hasBattery: true,
      );
    }

    // ========== GARMIN ==========
    if (name.contains('garmin')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasSpO2: true,
        hasTemperature: false,
        hasSteps: true,
        hasDistance: true,
        hasCalories: true,
        hasSleep: true,
        hasStress: true,
        hasRespiratoryRate: true,
        hasBattery: true,
      );
    }

    // ========== APPLE WATCH (limited BLE) ==========
    if (name.contains('apple') || name.contains('watch')) {
      return DeviceCapabilities(
        hasHeartRate: true,
        hasHRV: true,
        hasBattery: true,
      );
    }

    // ========== GENERIC / UNKNOWN ==========
    // Faqat standard BLE servicelarni qo'llab-quvvatlaydi
    return DeviceCapabilities(
      hasHeartRate: true,  // Aksariyat qurilmalarda bor
      hasHRV: true,        // HR bilan birga keladi
      hasBattery: true,    // Standart service
    );
  }
}

